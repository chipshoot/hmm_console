import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../contacts/domain/contact_groups.dart';
import '../../../contacts/domain/contact_hubs.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/contact_labels.dart';
import '../../../contacts/presentation/widgets/contact_photo.dart';
import '../../../contacts/states/contacts_state.dart';

/// Picks a contact to add to [hub]: those not on it yet, health providers
/// first, then everyone else. Tapping one adds it and closes the sheet.
Future<void> showHubContactPicker(
  BuildContext context, {
  String hub = 'health',
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _HubContactPicker(hub: hub),
);

class _HubContactPicker extends ConsumerWidget {
  const _HubContactPicker({required this.hub});
  final String hub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(contactsStateProvider).value ?? const <Contact>[];
    final off =
        [
          for (final c in all)
            if (!isOnHub(c, hub)) c,
        ]..sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
    final providers = [
      for (final c in off)
        if (isHealthRole(c.relationship.category)) c,
    ];
    final others = [
      for (final c in off)
        if (!isHealthRole(c.relationship.category)) c,
    ];

    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );

    Widget row(Contact c) => ListTile(
      key: Key('hub-picker-${c.id}'),
      leading: ContactPhoto(contact: c, size: 36),
      title: Text(c.displayName),
      subtitle: Text(relationshipLabel(c.relationship.category, l)),
      onTap: () async {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.of(context);
        // The sheet's own route: if it was swiped away meanwhile, popping
        // would close the screen underneath instead.
        final route = ModalRoute.of(context);
        try {
          await ref
              .read(contactsStateProvider.notifier)
              .setOnHub(c.id, hub, true);
        } catch (e) {
          debugPrint('Hub add failed (${e.runtimeType})');
          messenger.showSnackBar(
            SnackBar(content: Text(l.contactHubSaveFailed)),
          );
          return;
        }
        if (route?.isCurrent ?? false) navigator.pop();
      },
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (context, scroll) => ListView(
        controller: scroll,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(l.hubPickerTitle, style: theme.textTheme.titleMedium),
          ),
          if (off.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(l.hubPickerEmpty)),
            ),
          if (providers.isNotEmpty) ...[
            label(l.hubPickerProviders),
            for (final c in providers) row(c),
          ],
          if (others.isNotEmpty) ...[
            label(l.hubPickerOthers),
            for (final c in others) row(c),
          ],
        ],
      ),
    );
  }
}
