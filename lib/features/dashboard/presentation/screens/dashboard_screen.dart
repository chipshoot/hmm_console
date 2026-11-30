import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/route_names.dart';
import '../../../../core/network/idp_token_service.dart';
import '../../../../domain/entities/app_function.dart';
import '../../../auth/data/models/current_user.dart';
import '../../../auth/presentation/widges/hmm_session_expired_banner.dart';
import '../../../auth/providers/current_user_provider.dart';
import '../../../auth/providers/hmm_session_expired_provider.dart';
import '../../../auth/usecases/signout_usecase.dart';
import '../../../contacts/presentation/widgets/contact_photo.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../domain/home_tiles.dart';
import '../../providers/intro_card_provider.dart';
import '../../../settings/providers/home_hidden_tiles_provider.dart';
import '../widgets/defaults_intro_card.dart';
import '../../../../core/data/data_mode.dart';
import '../../../../core/data/sync/onedrive_auth.dart';
import '../../../../core/data/sync/sync_controller.dart';
import '../../../../core/data/sync/sync_indicator_state.dart';
import '../../../../core/data/sync/widgets/sync_status_dot.dart';
import '../../../settings/presentation/widgets/sync_status_card.dart';
import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../calendar/contract/calendar_errors.dart';
import '../../../calendar/notifications/notification_gateway.dart';
import '../../../calendar/states/remind_on_device_provider.dart';
import '../../../calendar/states/reminders_inbox_state.dart';
import '../../../activity/presentation/activity_summary.dart';
import '../../../activity/states/health_minutes_today.dart';
import '../../../glucose/domain/glucose_range.dart';
import '../../../glucose/presentation/widgets/glucose_row.dart'
    show glucoseBandColor;
import '../../../glucose/states/glucose_list_state.dart'
    show glucoseClockProvider;
import '../../../glucose/states/glucose_settings_providers.dart';
import '../../../glucose/states/last_glucose_reading.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ScaffoldMessenger.of(context).clearSnackBars();
    });
    _restoreUserIfNeeded();
  }

  Future<void> _restoreUserIfNeeded() async {
    if (ref.read(currentUserProvider) != null) return;
    final claims = await ref.read(idpTokenServiceProvider).getStoredClaims();
    if (claims != null && mounted) {
      ref
          .read(currentUserProvider.notifier)
          .setUser(
            CurrentUserDataModel(
              uid: claims['sub'] as String? ?? '',
              email: claims['email'] as String?,
              displayName: claims['name'] as String?,
              photoUrl: claims['picture'] as String?,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final colorScheme = Theme.of(context).colorScheme;
    // The IdP ended the Hmm session: stop greeting the user by an account
    // that is no longer signed in.
    ref.listen(hmmSessionExpiredProvider, (_, next) {
      if (next.value != null && ref.read(currentUserProvider) != null) {
        ref.read(currentUserProvider.notifier).setUser(null);
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(user, colorScheme),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 584),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 48),
                        _buildBrandText(colorScheme),
                        const SizedBox(height: 32),
                        _buildSearchBar(colorScheme),
                        const SizedBox(height: 24),
                        // Shows only when the Hmm session expired
                        // (local / cloudStorage); otherwise takes no space.
                        const HmmSessionExpiredBanner(),
                        // First-run defaults greeter. Hides itself after
                        // the user acknowledges; never returns.
                        if (!ref.watch(introCardSeenProvider)) ...[
                          const DefaultsIntroCard(),
                          const SizedBox(height: 24),
                        ],
                        _buildShortcuts(colorScheme),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(CurrentUserDataModel? user, ColorScheme colorScheme) {
    final displayName = user?.displayName ?? user?.email?.split('@').first;
    final greeting = _getGreeting();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            displayName != null ? '$greeting, $displayName' : greeting,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          const _RemindersBell(),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _showUserMenu,
            child: ListenableBuilder(
              // The identical subscription SyncStatusCard uses: the
              // controller is a ChangeNotifier and fires on every status
              // transition. No new stream — and without THIS the dot would
              // be a photograph of startup.
              listenable: ref.watch(syncControllerProvider),
              builder: (context, _) {
                final state = syncIndicatorStateFor(
                  ref.read(syncControllerProvider).status,
                  ref.watch(dataModeProvider),
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildAvatar(user, colorScheme),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: SyncStatusDot(state: state),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The owner's "Me" contact card first (its photo or initials; works with
  /// no login), then the Hmm login, else a person icon — never a bare '?'.
  Widget _buildAvatar(CurrentUserDataModel? user, ColorScheme colorScheme) {
    return KeyedSubtree(
      key: const Key('dashboardAvatar'),
      child: _avatarContent(user, colorScheme),
    );
  }

  Widget _avatarContent(CurrentUserDataModel? user, ColorScheme colorScheme) {
    final me = ref.watch(selfContactProvider);
    if (me != null) return ContactPhoto(contact: me, size: 36);

    final photoUrl = user?.photoUrl;
    final name = user?.displayName ?? user?.email?.split('@').first;
    final initials = _getInitials(name);
    final Widget label = initials == null
        ? Icon(
            Icons.person_outline,
            size: 18,
            color: colorScheme.onPrimaryContainer,
          )
        : Text(
            initials,
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          );

    if (photoUrl != null) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: colorScheme.primaryContainer,
        backgroundImage: NetworkImage(photoUrl),
        onBackgroundImageError: (_, _) {},
        child: label,
      );
    }

    return CircleAvatar(
      radius: 18,
      backgroundColor: colorScheme.primaryContainer,
      child: label,
    );
  }

  Widget _buildBrandText(ColorScheme colorScheme) {
    return Text(
      'Hmm',
      style: TextStyle(
        fontSize: 64,
        fontWeight: FontWeight.w400,
        color: colorScheme.primary,
        letterSpacing: -1,
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colorScheme) {
    final l = AppLocalizations.of(context);
    // The home search bar is now the entry to the universal launcher.
    // Tapping it opens the focused search route where a leading '/'
    // triggers function search (plain text is reserved for the future
    // AI assistant). Read-only here so the launcher owns the input.
    return GestureDetector(
      onTap: () => context.pushNamed(RouterNames.launcherSearch.name),
      child: AbsorbPointer(
        child: TextField(
          enabled: false,
          decoration: InputDecoration(
            hintText: l.launcherSearchHint,
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.5,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShortcuts(ColorScheme colorScheme) {
    final hidden = ref.watch(effectiveHiddenTilesProvider);
    return Wrap(
      spacing: 24,
      runSpacing: 20,
      alignment: WrapAlignment.center,
      children: homeTiles
          .where((f) => !hidden.contains(f.route))
          .map((f) => _buildShortcutItem(f, colorScheme))
          .toList(),
    );
  }

  Widget _buildShortcutItem(AppFunction function, ColorScheme colorScheme) {
    return InkWell(
      onTap: () => _navigateToFunction(function),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: colorScheme.secondaryContainer,
              child: Text(function.icon, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(height: 8),
            Text(
              homeTileTitle(function, AppLocalizations.of(context)),
              style: TextStyle(fontSize: 12, color: colorScheme.onSurface),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            if (function.route == 'activity')
              _buildActivitySubtitle(colorScheme),
            if (function.route == 'glucose') _buildGlucoseSubtitle(colorScheme),
          ],
        ),
      ),
    );
  }

  /// Today's health minutes under the Activity tile. In Cloud API mode the
  /// tile stays (like Calendar's) and says the log is unavailable.
  Widget _buildActivitySubtitle(ColorScheme colorScheme) {
    final l = AppLocalizations.of(context);
    final minutes = ref.watch(healthMinutesTodayProvider);
    final text = minutes.when(
      data: (m) => switch (m) {
        null => l.activityNotAvailableShort,
        0 => l.activityNoneToday,
        _ => l.activityActiveToday(activityDurationText(m, l)),
      },
      loading: () => null,
      error: (_, _) => null,
    );
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant),
      textAlign: TextAlign.center,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// The newest glucose reading under the Glucose tile, with a band dot when
  /// a target range is set. Cloud API keeps the tile and says unavailable.
  Widget _buildGlucoseSubtitle(ColorScheme colorScheme) {
    final l = AppLocalizations.of(context);
    final style = TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant);
    final String? text;
    Color? dot;
    if (ref.watch(dataModeProvider) == DataMode.cloudApi) {
      text = l.activityNotAvailableShort;
    } else {
      final async = ref.watch(lastGlucoseReadingProvider);
      final reading = async.value;
      if (reading != null) {
        final unit = ref.watch(glucoseDisplayUnitProvider);
        final band = bandFor(reading.glucose, ref.watch(glucoseRangeProvider));
        if (band != null) dot = glucoseBandColor(band, colorScheme);
        final now = ref.read(glucoseClockProvider)();
        text = l.glucoseTileLast(
          reading.glucose.display(unit),
          syncRelativeTime(reading.takenAt.utc, l, now: now),
        );
      } else {
        text = async.isLoading ? null : l.glucoseTileNone;
      }
    }
    if (text == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (dot != null) ...[
          Container(
            key: const ValueKey('glucose-tile-band-dot'),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: Text(
            text,
            style: style,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _showUserMenu() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final isApple =
        Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.macOS;

    final controller = ref.read(syncControllerProvider);
    final status = controller.status;
    final state = syncIndicatorStateFor(status, ref.read(dataModeProvider));
    final auth = isAuthFailure(status);
    final email = ref.read(currentUserProvider)?.email;
    final title = email == null ? null : l.syncSheetSignedInAs(email);
    // No cloud, no sync line and no sync action — the sheet is just Settings
    // and Sign out, as before.
    final hasCloud = state != SyncIndicatorState.none;
    final statusLine = [
      syncStatusHeadline(status, l),
      if (auth) l.syncSheetAuthExpired,
    ].join('\n');

    // The first action is the FIX for the specific failure, never a generic
    // retry: an expired sign-in gets "Sign in again", because a retry would
    // fail exactly the same way.
    final Future<void> Function() firstAction = auth
        ? () async {
            // cloudStorage failures are OneDrive sign-ins, not the Hmm one.
            if (ref.read(dataModeProvider) == DataMode.cloudStorage) {
              try {
                await ref.read(oneDriveAuthProvider).signIn();
                if (!mounted) return;
                ref.invalidate(oneDriveAuthStateProvider);
                // Clears the failure banner now that sign-in succeeded.
                await controller.triggerManualSync();
              } on OneDriveAuthException catch (e) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(e.message),
                    duration: const Duration(seconds: 6),
                  ),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(l.settingsSignInOneDriveFailed('$e')),
                    duration: const Duration(seconds: 6),
                  ),
                );
              }
            } else {
              await ref.read(signOutUseCaseProvider).signOut();
            }
          }
        : () async {
            final proceed = await confirmManualSyncIfOnCellular(context, ref);
            if (!proceed) return;
            await controller.triggerManualSync();
          };
    final firstLabel = auth ? l.syncSheetSignInAgain : l.syncSheetSyncNow;

    if (isApple) {
      showCupertinoModalPopup(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: title == null ? null : Text(title),
          message: hasCloud ? Text(statusLine) : null,
          actions: [
            if (hasCloud)
              CupertinoActionSheetAction(
                key: const Key('syncSheetFirstAction'),
                onPressed: () {
                  Navigator.pop(ctx);
                  firstAction();
                },
                child: Text(firstLabel),
              ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/settings');
              },
              child: Text(l.dashboardSettings),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.commonCancel),
          ),
        ),
      );
    } else {
      final RenderBox button = context.findRenderObject() as RenderBox;
      final overlay =
          Overlay.of(context).context.findRenderObject() as RenderBox;
      final position = RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(
            button.size.bottomRight(Offset.zero),
            ancestor: overlay,
          ),
        ),
        Offset.zero & overlay.size,
      );
      final value = await showMenu<String>(
        context: context,
        position: position,
        items: [
          PopupMenuItem(
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(title, style: Theme.of(context).textTheme.labelLarge),
                if (hasCloud)
                  Text(
                    statusLine,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (hasCloud)
            PopupMenuItem(
              key: const Key('syncSheetFirstAction'),
              value: 'sync_first',
              child: Row(
                children: [
                  Icon(auth ? Icons.login : Icons.sync, size: 20),
                  const SizedBox(width: 12),
                  Text(firstLabel),
                ],
              ),
            ),
          PopupMenuItem(
            value: 'settings',
            child: Row(
              children: [
                Icon(Icons.settings, size: 20),
                SizedBox(width: 12),
                Text(l.dashboardSettings),
              ],
            ),
          ),
        ],
      );
      if (!mounted) return;
      if (value == 'sync_first') {
        await firstAction();
      } else if (value == 'settings') {
        context.push('/settings');
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Null when there is no usable name (the avatar shows a person icon).
  String? _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return null;
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }

  void _navigateToFunction(AppFunction function) {
    final l = AppLocalizations.of(context);
    switch (function.route) {
      case 'automobile':
        context.push('/automobiles');
      case 'notes':
        context.push('/notes');
      case 'cheatsheets':
        context.pushNamed(RouterNames.cheatsheets.name);
      case 'contacts':
        context.pushNamed(RouterNames.contacts.name);
      case 'calendar':
        context.pushNamed(RouterNames.calendar.name);
      case 'activity':
        context.pushNamed(RouterNames.activity.name);
      case 'glucose':
        context.pushNamed(RouterNames.glucose.name);
      case 'health':
        context.pushNamed(RouterNames.health.name);
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.dashboardComingSoon(function.title)),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
    }
  }
}

/// Fired calendar reminders not yet seen; opens the reminders list. Hidden
/// where no reminders show: "Remind on this device" off, or Cloud API mode
/// (recognised from the inbox's error).
class _RemindersBell extends ConsumerWidget {
  const _RemindersBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Web and desktop never run ReminderSync, so nothing would ever show.
    if (!calendarRemindersSupported) return const SizedBox.shrink();
    if (!ref.watch(remindOnDeviceProvider)) return const SizedBox.shrink();
    final inbox = ref.watch(remindersInboxProvider);
    // Shown once the first load settles, so Cloud API mode never flashes it.
    if (!inbox.hasValue && !inbox.hasError) return const SizedBox.shrink();
    if (inbox.hasError && isCalendarCloudApiUnavailable(inbox.error!)) {
      return const SizedBox.shrink();
    }
    final unseen = inbox.value?.unseen ?? 0;
    return HmmIconButton(
      icon: adaptiveIcon(
        context,
        material: Icons.notifications_outlined,
        apple: CupertinoIcons.bell,
      ),
      tooltip: AppLocalizations.of(context).dashboardRemindersTooltip,
      badgeCount: unseen,
      onPressed: () => context.pushNamed(RouterNames.calendarReminders.name),
    );
  }
}
