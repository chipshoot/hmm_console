import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/settings/domain/sync_settings.dart';
import '../attachments/attachments_pulled_signal.dart';
import '../../../features/settings/providers/sync_settings_provider.dart';
import 'sync_models.dart';
import 'sync_orchestrator.dart';

/// Why a sync was kicked off. Surfaced into [SyncStatus.lastReason] so the
/// settings UI can show "Synced from background" vs "Synced periodically"
/// when useful for debugging.
enum SyncTriggerReason {
  /// User tapped the Sync Now button — bypasses the throttle window.
  manual,

  /// App returned to the foreground (debounced — see
  /// [SyncController.foregroundDebounce]).
  appForeground,

  /// App is going to the background — best-effort push of pending edits
  /// before the OS may suspend us.
  appBackground,

  /// 10-minute safety-net timer while the app is in `resumed`.
  periodic,

  /// A note (or gas log — gas logs are notes, see
  /// `LocalHmmNoteRepository`) was successfully written locally.
  /// Debounced by [SyncController.localChangeDebounce] so a burst of
  /// edits collapses into one sync. Fired via
  /// [SyncController.notifyLocalChange].
  localChange,

  /// The device's network changed while a sync was waiting for Wi-Fi.
  networkRestored,
}

/// Snapshot of sync state that the UI binds to via [SyncController] (a
/// [ChangeNotifier]). Pure value object so widgets can rebuild reliably
/// on update.
class SyncStatus {
  const SyncStatus({
    this.isSyncing = false,
    this.lastSyncAt,
    this.lastResult,
    this.lastReason,
    this.consecutiveFailures = 0,
    this.lastAutoTriggerSkippedForNetwork = false,
  });

  /// True while a sync is in flight (between [SyncController._runSync]
  /// start and its `finally` block).
  final bool isSyncing;

  /// When the most recent sync **completed** (not when it started).
  /// Null if no sync has ever run in this app process.
  final DateTime? lastSyncAt;

  /// Full result of the most recent sync. Null if no sync has run.
  final SyncResult? lastResult;

  /// Trigger that fired the most recent sync.
  final SyncTriggerReason? lastReason;

  /// Number of failed syncs in a row. Resets to 0 on any success. Used
  /// by the settings UI to escalate from a transient snackbar to a
  /// persistent badge after a few failures in a row (decision B2 in
  /// task_plan.md).
  final int consecutiveFailures;

  /// True if the most recent auto-trigger was suppressed by the
  /// WiFi-only network policy (device is on cellular / no network).
  /// Drives the "Waiting for WiFi" state of [SyncStatusCard]. Cleared
  /// to false whenever a sync actually runs (success or failure) —
  /// it's a transient banner, not a sticky error.
  final bool lastAutoTriggerSkippedForNetwork;

  SyncStatus _copyWith({
    bool? isSyncing,
    DateTime? lastSyncAt,
    SyncResult? lastResult,
    SyncTriggerReason? lastReason,
    int? consecutiveFailures,
    bool? lastAutoTriggerSkippedForNetwork,
  }) {
    return SyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastResult: lastResult ?? this.lastResult,
      lastReason: lastReason ?? this.lastReason,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      lastAutoTriggerSkippedForNetwork:
          lastAutoTriggerSkippedForNetwork ??
          this.lastAutoTriggerSkippedForNetwork,
    );
  }
}

/// Function shape that [SyncController] calls when it decides to sync.
/// Production-wired to `() => orchestrator.syncNow()`; tests pass a fake
/// that returns canned [SyncResult]s and counts invocations.
typedef SyncAction = Future<SyncResult> Function();

/// Returns `true` when an auto-trigger is allowed to fire right now.
/// Production wiring composes WiFi-only network policy + connectivity
/// probe (Phase C); the default `(() async => true)` opts every controller
/// into "always allowed", which keeps tests + non-network-aware callers
/// simple.
typedef CanAutoSyncCheck = Future<bool> Function();

/// Pluggable clock so tests can drive throttle + periodic timing without
/// `await Future.delayed(...)`.
typedef ClockNow = DateTime Function();

DateTime _defaultNow() => DateTime.now().toUtc();

/// Schedules automatic sync passes on top of [SyncOrchestrator]:
///
///   - On app **foreground** (`AppLifecycleState.resumed`): wait
///     [foregroundDebounce] then fire (debounce avoids double-firing on
///     rapid iOS lifecycle bounces during phone calls / notifications).
///   - On app **background** (`AppLifecycleState.paused`): fire
///     immediately — best-effort push before the OS may suspend us.
///   - Every [periodicInterval] while the app is in `resumed`: fire
///     (safety net for long-lived foreground sessions).
///   - User tap on Sync Now (route via [triggerManualSync]): fire
///     immediately, **bypassing the throttle** (the user just asked).
///
/// All auto-triggers (everything except manual) share a single
/// [throttle] window — if the previous sync started less than
/// [throttle] ago, a new auto-trigger is dropped silently. In-flight
/// syncs always short-circuit further triggers (manual or auto) until
/// done.
///
/// Failures are not exposed by throwing — they live in
/// [SyncStatus.lastResult] / [SyncStatus.consecutiveFailures] so the
/// settings UI can decide how loud to be (transient snackbar vs
/// persistent badge after 3 in a row — decision B2).
class SyncController extends ChangeNotifier with WidgetsBindingObserver {
  SyncController({
    required SyncAction syncAction,
    CanAutoSyncCheck? canAutoSync,
    this.throttle = const Duration(seconds: 30),
    this.periodicInterval = const Duration(minutes: 10),
    this.foregroundDebounce = const Duration(milliseconds: 250),
    this.localChangeDebounce = const Duration(seconds: 8),
    ClockNow now = _defaultNow,
    this.onResult,
  }) : _syncAction = syncAction,
       _canAutoSync = canAutoSync ?? _alwaysAllow,
       _now = now;

  /// Called with every finished sync's result (failures included), after
  /// [status] updates.
  final void Function(SyncResult)? onResult;

  final SyncAction _syncAction;
  final CanAutoSyncCheck _canAutoSync;
  final Duration throttle;
  final Duration periodicInterval;
  final Duration foregroundDebounce;

  /// Debounce window for [notifyLocalChange] — a burst of note/gas-log
  /// writes within this window collapses into a single auto-sync. See
  /// Architecture §1 in `docs/superpowers/specs/2026-07-15-sync-safety-persistent-access-design.md`.
  final Duration localChangeDebounce;
  final ClockNow _now;

  static Future<bool> _alwaysAllow() async => true;

  Timer? _periodicTimer;
  Timer? _foregroundDebounceTimer;
  Timer? _localChangeDebounceTimer;
  DateTime? _lastSyncStartedAt;
  SyncStatus _status = const SyncStatus();
  bool _started = false;

  /// True while a [runExclusive] body runs (e.g. the daily note purge).
  bool _exclusiveBusy = false;
  Completer<void>? _exclusiveDone;

  SyncStatus get status => _status;

  /// Whether [start] has registered the lifecycle observer + periodic
  /// timer for this instance. Exposed so the wiring that re-starts a
  /// recreated controller (root widget) can be regression-tested.
  bool get isStarted => _started;

  /// Register the binding observer + start the periodic timer. Idempotent
  /// — repeat calls are no-ops. Call from the root widget's
  /// `initState()` once auth has resolved.
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _restartPeriodicTimer();
  }

  /// Mirror of [start] — call from the root widget's `dispose()` and on
  /// logout. Cancels both timers + removes the binding observer.
  void stop() {
    if (!_started) return;
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    _periodicTimer?.cancel();
    _periodicTimer = null;
    _foregroundDebounceTimer?.cancel();
    _foregroundDebounceTimer = null;
    _localChangeDebounceTimer?.cancel();
    _localChangeDebounceTimer = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // Debounce: iOS often fires resumed → inactive → resumed in
        // quick succession when a notification banner drops. Wait
        // [foregroundDebounce] so the trigger only counts the user's
        // actual return.
        _foregroundDebounceTimer?.cancel();
        _foregroundDebounceTimer = Timer(foregroundDebounce, () {
          triggerAutoSync(SyncTriggerReason.appForeground);
        });
        _restartPeriodicTimer();
        break;
      case AppLifecycleState.paused:
        // Cancel any pending foreground-debounce + the periodic timer
        // (no point running it while backgrounded). Best-effort fire
        // the background push.
        _foregroundDebounceTimer?.cancel();
        _foregroundDebounceTimer = null;
        _periodicTimer?.cancel();
        _periodicTimer = null;
        // Flush a pending localChange debounce NOW rather than waiting
        // out the full window — the OS may suspend us before it fires.
        // The resulting trigger still goes through the normal throttle +
        // network gate in triggerAutoSync.
        final hadPendingLocalChange = _localChangeDebounceTimer != null;
        _localChangeDebounceTimer?.cancel();
        _localChangeDebounceTimer = null;
        unawaited(
          triggerAutoSync(
            hadPendingLocalChange
                ? SyncTriggerReason.localChange
                : SyncTriggerReason.appBackground,
          ),
        );
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // Don't sync on these transitions — they fire too often (phone
        // calls, control center, app switcher peek) and aren't reliable
        // signals of intent.
        break;
    }
  }

  /// Fire a sync triggered by lifecycle / timer. Drops silently when:
  ///   - a sync is already in flight
  ///   - the 30-s throttle window hasn't elapsed
  ///   - the injected [CanAutoSyncCheck] returns false (production wires
  ///     this to "WiFi-only policy is on AND device is on cellular")
  /// Returns the [SyncResult] when it actually ran, null when skipped.
  /// When the network policy was the reason for the skip, sets
  /// [SyncStatus.lastAutoTriggerSkippedForNetwork] so the UI can show
  /// "Waiting for WiFi". Throttle / in-flight skips don't touch that
  /// flag — they're invisible to the UI.
  Future<SyncResult?> triggerAutoSync(SyncTriggerReason reason) async {
    if (_status.isSyncing || _exclusiveBusy) return null;
    if (_lastSyncStartedAt != null &&
        _now().difference(_lastSyncStartedAt!) < throttle) {
      return null;
    }
    // Claim the in-flight slot synchronously, BEFORE awaiting the gate.
    // Otherwise a manual-or-auto trigger that fires while we're paused
    // at `await _canAutoSync()` would see `isSyncing == false` and
    // double-run the sync. We don't notify yet — the UI shouldn't
    // flicker "Syncing…" when the gate is about to reject.
    _status = _status._copyWith(isSyncing: true, lastReason: reason);
    return _executeWithGate(reason);
  }

  /// True while a sync or an exclusive run (e.g. the daily purge) is in
  /// flight. "Sync now" checks this before asking anything.
  bool get isBusy => _status.isSyncing || _exclusiveBusy;

  /// The device's network changed. While the "Waiting for WiFi" status is
  /// up, re-checks the policy now instead of waiting for the next periodic
  /// tick: if syncing is allowed again, the status clears and the waiting
  /// sync runs at once (it was only waiting for this, so the throttle
  /// doesn't apply). Otherwise nothing changes.
  Future<void> networkChanged() async {
    if (!_status.lastAutoTriggerSkippedForNetwork || isBusy) return;
    if (!await _canAutoSync()) return;
    _status = _status._copyWith(lastAutoTriggerSkippedForNetwork: false);
    notifyListeners();
    _lastSyncStartedAt = null;
    await triggerAutoSync(SyncTriggerReason.networkRestored);
  }

  /// User-initiated sync. Bypasses the throttle and the auto-sync gate
  /// (the user just asked — see decision C1 in `task_plan.md`; the
  /// settings UI handles the cellular-warn confirm dialog before calling
  /// us). Still respects in-flight: if a sync is already running, this
  /// returns null immediately.
  Future<SyncResult?> triggerManualSync() async {
    // The user asked: wait out an exclusive run (e.g. the daily purge)
    // instead of silently dropping, then proceed as a normal manual sync.
    final busy = _exclusiveDone;
    if (_exclusiveBusy && busy != null) await busy.future;
    if (_status.isSyncing || _exclusiveBusy) return null;
    _lastSyncStartedAt = _now();
    _status = _status._copyWith(
      isSyncing: true,
      lastReason: SyncTriggerReason.manual,
    );
    notifyListeners();
    return _executeAction(SyncTriggerReason.manual);
  }

  /// Call after a successful local write to a note (or gas log — gas logs
  /// are notes, see `LocalHmmNoteRepository`) when a sync orchestrator is
  /// active. Callers are responsible for the "orchestrator active" gate
  /// (see `localHmmNoteRepositoryProvider` in
  /// `local_hmm_note_repository.dart`) — this method itself has no
  /// opinion on DataMode. (Re)starts [localChangeDebounce]; a burst of
  /// calls collapses into a single [triggerAutoSync]
  /// ([SyncTriggerReason.localChange]) call once the burst goes quiet.
  /// Flushed immediately (bypassing the wait) on app-background — see
  /// [didChangeAppLifecycleState] — and cancelled by [stop]/[dispose].
  void notifyLocalChange() {
    _localChangeDebounceTimer?.cancel();
    _localChangeDebounceTimer = Timer(localChangeDebounce, () {
      triggerAutoSync(SyncTriggerReason.localChange);
    });
  }

  /// Run [body] with sync locked out: returns null WITHOUT running it when a
  /// sync (or another exclusive run) is in flight; while it runs, every
  /// auto trigger is dropped (the next periodic/foreground trigger catches
  /// up) while [triggerManualSync] waits for the run to finish, then syncs.
  /// Used by the daily Recently-Deleted purge, which must never interleave
  /// with a sync. Errors from [body] propagate; the slot is always released.
  Future<T?> runExclusive<T>(Future<T> Function() body) async {
    if (_status.isSyncing || _exclusiveBusy) return null;
    _exclusiveBusy = true;
    final done = _exclusiveDone = Completer<void>();
    try {
      return await body();
    } finally {
      _exclusiveBusy = false;
      _exclusiveDone = null;
      done.complete();
    }
  }

  /// Auto-sync's two-phase tail after the synchronous claim: first
  /// award the network gate, then either skip with the "Waiting for
  /// WiFi" flag or proceed to the action.
  Future<SyncResult?> _executeWithGate(SyncTriggerReason reason) async {
    final allowed = await _canAutoSync();
    if (!allowed) {
      final wasAlreadyFlagged = _status.lastAutoTriggerSkippedForNetwork;
      _status = _status._copyWith(
        isSyncing: false,
        lastAutoTriggerSkippedForNetwork: true,
      );
      // Only notify if the flag actually changed — avoids per-tick
      // rebuild storms when periodic timers keep firing while
      // cellular-only.
      if (!wasAlreadyFlagged) notifyListeners();
      return null;
    }
    _lastSyncStartedAt = _now();
    notifyListeners(); // Now the UI shows the spinner.
    return _executeAction(reason);
  }

  /// Calls the injected [SyncAction] and wires the result back into
  /// [SyncStatus]. Assumes the caller has already claimed `isSyncing`
  /// and called `notifyListeners()` (or chose not to — for skip paths).
  Future<SyncResult> _executeAction(SyncTriggerReason reason) async {
    SyncResult result;
    try {
      result = await _syncAction();
    } catch (e) {
      // Wrap as a SyncResult.failed so the status surface stays
      // uniform — the orchestrator already does this for its own
      // errors, but a thrown exception from a fake or from network
      // tear-down lands here.
      result = SyncResult.failed(
        at: _now(),
        error: SyncError(
          recordType: 'transport',
          recordId: '-',
          message: 'Sync threw: $e',
        ),
      );
    }

    final ok = result.success;
    _status = SyncStatus(
      isSyncing: false,
      lastSyncAt: _now(),
      lastResult: result,
      lastReason: reason,
      consecutiveFailures: ok ? 0 : _status.consecutiveFailures + 1,
      // A real sync just ran — any prior "Waiting for WiFi" banner is
      // stale, clear it.
      lastAutoTriggerSkippedForNetwork: false,
    );
    notifyListeners();
    onResult?.call(result);
    return result;
  }

  void _restartPeriodicTimer() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(periodicInterval, (_) {
      triggerAutoSync(SyncTriggerReason.periodic);
    });
  }
}

/// Singleton SyncController per app process. Stops + restarts when the
/// sync orchestrator changes (i.e. when the user switches DataMode in
/// settings — the new orchestrator might point at a different cloud
/// provider). The root widget calls `.start()` after auth resolves.
///
/// The `canAutoSync` callback re-reads the current `SyncSettings` on every
/// invocation via `ref.read` — that way a user flipping the radio in
/// Settings → Sync over takes effect on the very next auto-trigger
/// without rebuilding the controller.
final syncControllerProvider = Provider<SyncController>((ref) {
  final orchestrator = ref.watch(syncOrchestratorProvider);
  final connectivity = Connectivity();
  final controller = SyncController(
    syncAction: orchestrator.syncNow,
    canAutoSync: () async {
      final policy = ref.read(syncSettingsProvider).networkPolicy;
      if (policy == SyncNetworkPolicy.anyNetwork) return true;
      // WiFi-only policy: only allow when the device reports WiFi in
      // its list of active connections. Cellular / none / VPN-on-cell
      // all block.
      final results = await connectivity.checkConnectivity();
      return results.contains(ConnectivityResult.wifi);
    },
    onResult: ref.read(attachmentsPulledSignalProvider).onSyncResult,
  );
  // Follow the current connection: back on Wi-Fi clears "Waiting for WiFi"
  // and runs the waiting sync, instead of up to a periodic interval later.
  final networkSub = connectivity.onConnectivityChanged.listen(
    (_) => controller.networkChanged(),
    onError: (Object _) {},
  );
  ref.onDispose(networkSub.cancel);
  ref.onDispose(controller.stop);
  return controller;
});
