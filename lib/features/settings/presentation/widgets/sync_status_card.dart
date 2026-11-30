import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/sync/sync_controller.dart';
import '../../../../core/data/sync/sync_models.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/sync_settings.dart';
import '../../providers/sync_settings_provider.dart';

/// Shows the live sync state and surfaces a manual "Sync Now" button.
/// Binds to [SyncController] (a [ChangeNotifier]) so it rebuilds whenever
/// the controller pushes a new [SyncStatus] — no Riverpod state stream
/// needed.
///
/// States rendered:
///   - Syncing… (spinner)
///   - Synced N ago (idle, success)
///   - Waiting for WiFi (auto-sync was skipped by WiFi-only policy)
///   - Last sync failed (transient banner)
///   - Sync failing — persistent badge after 3+ consecutive failures
///   - Never synced (idle, fresh app)
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(syncControllerProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _Body(controller: controller),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.controller});

  final SyncController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = controller.status;
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    // The wording comes from syncStatusHeadline, shared with the dashboard
    // sheet; this block only chooses the icon and colour to go with it.
    final headline = syncStatusHeadline(status, l);
    Widget leading;
    Color? headlineColor;

    if (status.isSyncing) {
      leading = const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (status.consecutiveFailures >= 3) {
      // Persistent badge after 3 failures in a row (decision B2 in
      // task_plan.md). At this point the user should notice — a
      // transient snackbar isn't enough.
      leading = Icon(Icons.error, color: theme.colorScheme.error);
      headlineColor = theme.colorScheme.error;
    } else if (status.lastAutoTriggerSkippedForNetwork) {
      // WiFi-only policy blocked the most recent auto-trigger. Stays
      // visible until the next real sync runs (manual or auto when
      // WiFi comes back).
      leading = Icon(Icons.wifi_off, color: theme.colorScheme.tertiary);
    } else if (status.lastResult != null && !status.lastResult!.success) {
      leading = Icon(Icons.warning_amber, color: theme.colorScheme.tertiary);
    } else if (status.lastSyncAt != null) {
      leading = Icon(Icons.cloud_done, color: theme.colorScheme.primary);
    } else {
      leading = const Icon(Icons.cloud_off);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headline,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: headlineColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (status.lastResult != null &&
                      !status.isSyncing &&
                      !status.lastAutoTriggerSkippedForNetwork &&
                      status.lastResult!.errors.isNotEmpty)
                    // Clipped to keep the card compact; a tap shows the
                    // whole text. The clipped tail is often the part that
                    // matters (Graph's error body), so it must be reachable.
                    GestureDetector(
                      key: const Key('syncErrorLine'),
                      onTap: () => _showSyncError(
                        context,
                        status.lastResult!.errors.first.message,
                      ),
                      child: Text(
                        status.lastResult!.errors.first.message,
                        style: theme.textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  // Where the last run's time went. "Sync is slow" is only
                  // answerable if the phase that was slow is named; the
                  // total alone would just confirm the complaint.
                  if (status.lastResult?.timing != null && !status.isSyncing)
                    Text(
                      key: const Key('syncTimingLine'),
                      _timingLine(status.lastResult!.timing!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: status.isSyncing
                  ? null
                  : () async {
                      final proceed = await confirmManualSyncIfOnCellular(
                        context,
                        ref,
                      );
                      if (!proceed) return;
                      await controller.triggerManualSync();
                    },
              child: Text(l.settingsSyncNow),
            ),
          ],
        ),
      ),
    );
  }

  /// Human-readable "N minutes/hours/days ago".
  ///
  /// Plural forms come from the ARB rather than a `s`-appending ternary:
  /// Chinese has no plural inflection, so the old approach had no correct
  /// translation at all.
}

/// Full text of a sync error, selectable and copyable, so a report can
/// carry the exact message instead of whatever fitted on the card.
Future<void> _showSyncError(BuildContext context, String message) {
  final l = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.syncErrorTitle),
      content: SingleChildScrollView(
        child: SelectableText(
          message,
          key: const Key('syncErrorDetail'),
          style: Theme.of(ctx).textTheme.bodySmall,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: message));
            if (!ctx.mounted) return;
            ScaffoldMessenger.maybeOf(
              ctx,
            )?.showSnackBar(SnackBar(content: Text(l.syncErrorCopied)));
          },
          child: Text(l.commonCopy),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l.commonClose),
        ),
      ],
    ),
  );
}

/// Shared confirm-dialog flow for any "manual sync" entry point. Returns
/// `true` when the caller should proceed (policy permits OR the user
/// tapped "Sync anyway"), `false` when the user cancelled.
///
/// Decision C1 in `task_plan.md`: a manual tap bypasses the WiFi-only
/// policy because the user just asked — but with a confirm dialog so a
/// fat-finger doesn't burn cellular data unexpectedly.
///
/// Lives at the top of this file (and not in `sync_controller.dart`) so
/// the controller stays UI-free; both the [SyncStatusCard]'s embedded
/// button and the standalone "Sync now" button in the Settings screen
/// route through this same helper.
Future<bool> confirmManualSyncIfOnCellular(
  BuildContext context,
  WidgetRef ref,
) async {
  // The sync state comes first: while a sync is already running there is
  // nothing to confirm, and asking about the network would be wrong.
  if (ref.read(syncControllerProvider).isBusy) {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(l.syncAlreadyRunning)));
    return false;
  }

  final policy = ref.read(syncSettingsProvider).networkPolicy;
  if (policy == SyncNetworkPolicy.anyNetwork) return true;

  final results = await Connectivity().checkConnectivity();
  if (results.contains(ConnectivityResult.wifi)) return true;

  if (!context.mounted) return false;
  final l = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.syncCellularTitle),
      content: Text(l.syncCellularBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.syncAnyway),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// One line describing [status], in the same priority order the card uses.
///
/// Shared with the dashboard's avatar sheet so the two never disagree about
/// what the sync state is called.
String syncStatusHeadline(SyncStatus status, AppLocalizations l) {
  if (status.isSyncing) return l.syncStatusSyncing;
  if (status.consecutiveFailures >= 3) {
    return l.syncStatusFailing(status.consecutiveFailures);
  }
  if (status.lastAutoTriggerSkippedForNetwork) return l.syncStatusWaitingWifi;
  if (status.lastResult != null && !status.lastResult!.success) {
    return l.syncStatusLastFailed;
  }
  if (status.lastSyncAt != null) {
    return l.syncStatusSynced(syncRelativeTime(status.lastSyncAt!, l));
  }
  return l.syncStatusNever;
}

String syncRelativeTime(DateTime past, AppLocalizations l, {DateTime? now}) {
  final delta = (now ?? DateTime.now()).toUtc().difference(past);
  if (delta.inSeconds < 60) return l.syncRelativeJustNow;
  if (delta.inMinutes < 60) return l.syncRelativeMinutes(delta.inMinutes);
  if (delta.inHours < 24) return l.syncRelativeHours(delta.inHours);
  return l.syncRelativeDays(delta.inDays);
}

/// e.g. `3.2s · slowest: attachments 1.9s`. Sub-second phases are shown in
/// milliseconds so a fast sync still reads as a number, not `0.0s`.
String _timingLine(SyncTiming t) {
  String fmt(Duration d) => d.inMilliseconds < 1000
      ? '${d.inMilliseconds}ms'
      : '${(d.inMilliseconds / 1000).toStringAsFixed(1)}s';
  final slow = t.slowest;
  return '${fmt(t.total)} · slowest: ${slow.name} ${fmt(t.phases[slow]!)}';
}
