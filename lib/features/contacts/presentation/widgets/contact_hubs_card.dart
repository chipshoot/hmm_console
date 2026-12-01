import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/contact_hubs.dart';
import '../../domain/entities/contact.dart';
import '../../states/contacts_state.dart';

String contactHubLabel(String hub, AppLocalizations l) => switch (hub) {
  'health' => l.contactHubHealth,
  _ => hub,
};

/// "On hubs": a switch per hub, for every contact. Any contact can be on
/// any hub; taking it off a hub leaves it in Contacts.
class ContactHubsCard extends ConsumerWidget {
  const ContactHubsCard({super.key, required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return Card(
      key: const Key('contact-hubs-card'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              l.contactHubsTitle,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final hub in contactHubIds)
            SwitchListTile.adaptive(
              key: Key('contact-hub-$hub'),
              title: Text(contactHubLabel(hub, l)),
              value: isOnHub(contact, hub),
              onChanged: (on) async {
                try {
                  await ref
                      .read(contactsStateProvider.notifier)
                      .setOnHub(contact.id, hub, on);
                } catch (e) {
                  debugPrint('Contact hub not saved (${e.runtimeType})');
                  messenger.showSnackBar(
                    SnackBar(content: Text(l.contactHubSaveFailed)),
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}
