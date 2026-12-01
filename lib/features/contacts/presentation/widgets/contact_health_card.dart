import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/undoable_action.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/contact_groups.dart';
import '../../domain/entities/contact.dart';
import '../../states/contacts_state.dart';
import '../contact_labels.dart';

/// The Health card on a provider's contact page: role, current or former
/// (with since/until), Show on Health hub, and Mark as former / Make current.
/// Nothing for contacts without a health role.
class ContactHealthCard extends ConsumerWidget {
  const ContactHealthCard({super.key, required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rel = contact.relationship;
    if (!isHealthRole(rel.category)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = isCurrentProvider(contact);
    final role = relationshipLabel(rel.category, l);
    final since = rel.healthStatusSince;
    final when = since == null ? null : DateFormat.yMMM().format(since);
    final status = current
        ? l.contactHealthStatusCurrent
        : l.contactHealthStatusFormer;
    final statusText = when == null
        ? status
        : '$status · ${current ? l.contactHealthSince(when) : l.contactHealthUntil(when)}';
    final notifier = ref.read(contactsStateProvider.notifier);

    Future<void> undoable(Future<List<Contact>> Function() action) async {
      List<Contact>? before;
      await showUndoableAction(
        context,
        busyKey: ('provider-status', contact.id),
        run: () async => before = await action(),
        undo: () async {
          if (before != null) await notifier.restoreProviders(before!);
        },
        done: l.contactHealthChanged,
        failed: l.contactHealthChangeFailed,
        undone: l.contactHealthChangeUndone,
        undoFailed: l.contactHealthChangeUndoFailed,
      );
    }

    return Card(
      key: const Key('contact-health-card'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              l.contactHealthTitle,
              style: theme.textTheme.titleSmall,
            ),
          ),
          ListTile(title: Text(l.contactHealthRole), trailing: Text(role)),
          ListTile(
            title: Text(statusText, key: const Key('contact-health-status')),
          ),
          if (current)
            SwitchListTile.adaptive(
              key: const Key('contact-health-show-on-hub'),
              title: Text(l.contactHealthShowOnHub),
              value: showsOnHealthHub(contact),
              onChanged: (on) => notifier.setShowOnHub(contact.id, on),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: current
                  ? OutlinedButton(
                      key: const Key('contact-health-mark-former'),
                      onPressed: () =>
                          undoable(() => notifier.markFormer(contact.id)),
                      child: Text(l.contactHealthMarkFormer),
                    )
                  : FilledButton.tonal(
                      key: const Key('contact-health-make-current'),
                      onPressed: () =>
                          undoable(() => notifier.makeCurrent(contact.id)),
                      child: Text(
                        l.contactHealthMakeCurrent(role.toLowerCase()),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
