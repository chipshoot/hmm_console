import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/help/help_button.dart';
import '../../../core/help/help_registry.dart';
import '../../../core/help/undoable_action.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/profiles/scan_profile.dart';
import '../domain/profiles/scan_profile_repository.dart';
import '../providers/doc_scan_providers.dart';

const _docType = 'fuelReceipt';

/// Per-device counters, refreshed whenever the profile list changes.
final _usageProvider = FutureProvider.autoDispose<Map<String, ProfileUsage>>((
  ref,
) async {
  await ref.watch(scanProfilesProvider(_docType).future);
  return (await ref.watch(profileUsageStoreProvider.future)).all();
});

/// Settings -> Scan profiles: the learned store profiles with status, scan
/// count and last use; swipe (Android) or touch and hold (iOS) to delete.
class ScanProfilesScreen extends ConsumerWidget {
  const ScanProfilesScreen({super.key});

  void _delete(BuildContext context, ScanProfile profile) {
    final l = AppLocalizations.of(context);
    // Captured before any await; the snackbar outlives this screen.
    final container = ProviderScope.containerOf(context, listen: false);
    Future<ScanProfileRepository> repo() =>
        container.read(scanProfileRepositoryProvider.future);
    showUndoableAction(
      context,
      run: () async => (await repo()).delete(profile.id),
      undo: () async => (await repo()).upsert(profile),
      done: l.docScanProfileDeleted,
      failed: l.docScanProfileDeleteFailed,
      undone: l.docScanProfileRestored,
      undoFailed: l.docScanProfileRestoreFailed,
      busyKey: ('scanProfileDelete', profile.id),
    );
  }

  Future<void> _showMenu(BuildContext context, ScanProfile profile) async {
    final l = AppLocalizations.of(context);
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(profile.name),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.commonDelete),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.commonCancel),
        ),
      ),
    );
    if (ok == true && context.mounted) _delete(context, profile);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final platform = Theme.of(context).platform;
    final apple =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    final profiles = ref.watch(scanProfilesProvider(_docType)).value;
    final usage = ref.watch(_usageProvider).value ?? const {};
    final loc = MaterialLocalizations.of(context);

    Widget row(ScanProfile p) {
      final u = usage[p.id] ?? const ProfileUsage.none();
      final status = p.status == ProfileStatus.trusted
          ? l.docScanProfileTrusted
          : l.docScanProfileDraft;
      final last = u.lastUsed == null
          ? l.docScanProfileNeverUsed
          : l.docScanProfileLastUsed(loc.formatMediumDate(u.lastUsed!));
      final tile = ListTile(
        key: ValueKey(p.id),
        title: Text(p.name),
        subtitle: Text(
          '$status · ${l.docScanProfileScans(u.successCount)} · $last',
        ),
        onLongPress: apple ? () => _showMenu(context, p) : null,
      );
      if (apple) return tile;
      return Dismissible(
        key: ValueKey('dismiss-${p.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          color: Theme.of(context).colorScheme.error,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.onError,
          ),
        ),
        // Delete now, then let the stream drop the row; the card springs back
        // until the repository re-emits.
        confirmDismiss: (_) async {
          _delete(context, p);
          return false;
        },
        child: tile,
      );
    }

    return AppScaffold(
      title: l.docScanProfilesTitle,
      actions: const [HelpButton(helpId: HelpId.scanProfiles)],
      slivers: [
        if (profiles != null && profiles.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l.docScanProfilesEmpty,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else if (profiles != null)
          SliverList.builder(
            itemCount: profiles.length,
            itemBuilder: (_, i) => row(profiles[i]),
          ),
      ],
    );
  }
}
