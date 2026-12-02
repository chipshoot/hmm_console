import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/repository_providers.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/help/undoable_action.dart';
import '../../../../core/navigation/route_names.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../cheatsheet/data/cheatsheet_launcher.dart';
import '../../../cheatsheet/domain/entities/cheatsheet_source.dart';
import '../../domain/address_format.dart';
import '../../domain/contact_links.dart';
import '../../domain/entities/contact.dart';
import '../../states/contacts_state.dart';
import '../birthday_text.dart';
import '../contact_labels.dart';
import '../../domain/contact_duplicates.dart';
import '../../states/contact_tags_state.dart';
import '../../domain/contact_groups.dart';
import '../../domain/contact_hubs.dart';
import '../widgets/contact_hubs_card.dart';
import '../widgets/contact_photo.dart';

/// Opens the edit screen for a contact. Overridable so tests can assert the
/// navigation.
final contactEditProvider = Provider<void Function(BuildContext, String)>(
  (ref) =>
      (context, id) => context.pushNamed(
        RouterNames.contactEdit.name,
        pathParameters: {'id': id},
      ),
);

/// Resolves by id through the repository, not the active-only list, so a
/// deactivated contact still renders. Watching the list state re-reads after
/// a save.
final contactByIdProvider = FutureProvider.autoDispose.family<Contact?, String>(
  (ref, id) async {
    await ref.watch(contactsStateProvider.future);
    final repo = ref.watch(contactRepositoryModeProvider);
    var c = await repo.getContact(id);
    // A contact merged into another opens that one (a link made on another
    // device before the merge synced). A few hops at most, never a loop.
    for (var hops = 0; hops < 3 && c != null && !c.isActivated; hops++) {
      final into = c.mergedInto;
      if (into == null) break;
      final next = await repo.getContact(into);
      if (next == null) break;
      c = next;
    }
    return c;
  },
);

class ContactDetailScreen extends ConsumerWidget {
  const ContactDetailScreen({super.key, required this.contactId});

  final String contactId;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    // Captured before any await: the snackbar outlives this screen.
    final state = ref.read(contactsStateProvider.notifier);
    final navigator = Navigator.of(context);
    var removed = false;
    await showUndoableAction(
      context,
      busyKey: ('contact-remove', contactId),
      run: () async {
        await state.deactivate(contactId);
        removed = true;
      },
      undo: () => state.restore(contactId),
      done: l.contactDeactivated,
      failed: l.contactDeactivateFailed,
      undone: l.contactDeactivateUndone,
      undoFailed: l.contactDeactivateUndoFailed,
    );
    if (removed && navigator.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(contactByIdProvider(contactId));
    final contact = async.value;

    // Merged away: show the contact it went into, with its own id for edit
    // and remove.
    if (contact != null && contact.id != contactId) {
      return ContactDetailScreen(contactId: contact.id);
    }

    if (contact == null) {
      return Scaffold(
        appBar: AppBar(
          actions: const [HelpButton(helpId: HelpId.contactDetail)],
        ),
        body: Center(
          child: async.isLoading
              ? const CircularProgressIndicator()
              : async.hasError
              ? Text(l.contactsLoadFailed)
              : Text(l.contactNotFound, key: const Key('contact-not-found')),
        ),
      );
    }

    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Scaffold(
      appBar: AppBar(
        actions: [
          HmmIconButton(
            icon: Icons.edit_outlined,
            tooltip: l.contactEditTooltip,
            onPressed: () => ref.read(contactEditProvider)(context, contactId),
          ),
          HmmIconButton(
            icon: Icons.delete_outline,
            tooltip: l.contactRemoveTooltip,
            onPressed: () => _remove(context, ref),
          ),
          const HelpButton(helpId: HelpId.contactDetail),
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(child: ContactPhoto(contact: contact, size: 120)),
          ),
          ListTile(
            title: Text(contact.displayName, style: theme.textTheme.titleLarge),
            subtitle: Text(
              contact.relationship.category == RelationshipCategory.other &&
                      (contact.relationship.customLabel ?? '').isNotEmpty
                  ? contact.relationship.customLabel!
                  : relationshipLabel(contact.relationship.category, l),
            ),
          ),
          if ((contact.englishName ?? '').trim().isNotEmpty)
            _FieldRow(
              label: l.contactEnglishName,
              value: contact.englishName!.trim(),
              icon: Icons.language,
              action: ValueAction.none,
            ),
          if (contactWorkLine(contact) case final work?)
            ListTile(
              key: const Key('contact-work-line'),
              leading: const Icon(Icons.business_outlined),
              title: Text(work),
            ),
          if (websiteUri(contact.website) case final site?)
            ListTile(
              key: const Key('contact-website'),
              leading: const Icon(Icons.public),
              title: Text(contact.website!.trim()),
              subtitle: Text(l.contactWebsiteLabel),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                bool ok;
                try {
                  ok = await ref.read(contactLauncherProvider)(site);
                } catch (_) {
                  ok = false;
                }
                if (!ok) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l.calendarLaunchFailed)),
                  );
                }
              },
            ),
          if (contact.birthday != null) ...[
            _FieldRow(
              label: l.contactBirthday,
              value: birthdayText(contact.birthday!, locale),
              display: birthdayDetailText(context, contact.birthday!),
              icon: Icons.cake,
              action: ValueAction.none,
            ),
            _RemindRow(contact: contact),
          ],
          ContactHubsCard(contact: contact),
          if (isHealthRole(contact.relationship.category) ||
              isOnHub(contact, 'health'))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: OutlinedButton.icon(
                key: const Key('contact-new-appointment'),
                icon: const Icon(Icons.event),
                label: Text(l.contactNewAppointment),
                onPressed: () => context.push(
                  '/calendar/event/new?kind=appointment&contact=${contact.id}',
                ),
              ),
            ),
          _TagChips(contactId: contact.id),
          if (contact.phones.isNotEmpty) ...[
            _Header(l.contactPhones),
            for (final p in contact.phones)
              _FieldRow(
                label: fieldLabelText(p.label, l),
                value: p.number,
                icon: Icons.call,
                action: ValueAction.call,
              ),
          ],
          if (contact.emails.isNotEmpty) ...[
            _Header(l.contactEmails),
            for (final e in contact.emails)
              _FieldRow(
                label: fieldLabelText(e.label, l),
                value: e.address,
                icon: Icons.email_outlined,
                action: ValueAction.none,
              ),
          ],
          if (contact.addresses.isNotEmpty) ...[
            _Header(l.contactAddresses),
            for (final a in contact.addresses)
              _FieldRow(
                label: fieldLabelText(a.label, l),
                value: a.value,
                // Structured: the country's lines. Otherwise as stored.
                display: displayAddress(a),
                icon: Icons.map_outlined,
                action: ValueAction.map,
              ),
          ],
          if ((contact.notes ?? '').isNotEmpty) ...[
            _Header(l.contactNotes),
            ListTile(title: Text(contact.notes!)),
          ],
        ],
      ),
    );
  }
}

/// Remind me: saves at once, with Undo.
class _RemindRow extends ConsumerWidget {
  const _RemindRow({required this.contact});
  final Contact contact;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool on) {
    final l = AppLocalizations.of(context);
    // Captured before any await: the snackbar outlives this widget.
    final state = ref.read(contactsStateProvider.notifier);
    final id = contact.id;
    return showUndoableAction(
      context,
      busyKey: ('contact-remind', id),
      run: () => state.setRemindBirthday(id, on),
      undo: () => state.setRemindBirthday(id, !on),
      done: on ? l.contactRemindOn : l.contactRemindOff,
      failed: l.contactRemindFailed,
      undone: l.contactRemindUndone,
      undoFailed: l.contactRemindUndoFailed,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ListTile(
      key: const Key('contact-remind'),
      leading: const Icon(Icons.notifications_active),
      title: Text(l.contactRemind),
      subtitle: Text(l.contactRemindHint),
      trailing: Switch.adaptive(
        value: contact.remindBirthday,
        onChanged: (v) => _toggle(context, ref, v),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _FieldRow extends ConsumerWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.action,
    this.display,
  });

  final String label;

  /// What a tap launches with.
  final String value;

  /// What is shown, when it differs from [value].
  final String? display;
  final IconData icon;
  final ValueAction action;

  Future<void> _launch(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(launchActionProvider)(action, value);
    } catch (e) {
      // Everything, Errors included: the user tapped a value and must hear
      // that it did not open. Logged by type only - never the value or uri.
      debugPrint(
        'ContactDetail: launching ${action.name} failed (${e.runtimeType})',
      );
      messenger.showSnackBar(SnackBar(content: Text(l.cheatsheetOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: Icon(icon),
    title: Text(display ?? value),
    subtitle: Text(label),
    onTap: action == ValueAction.none ? null : () => _launch(context, ref),
  );
}

/// The contact's tags, shared with Notes. Nothing when it has none.
class _TagChips extends ConsumerWidget {
  const _TagChips({required this.contactId});
  final String contactId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = switch (ref.watch(contactTagsProvider)) {
      AsyncData(:final value) => value[contactId] ?? const [],
      _ => const [],
    };
    if (tags.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(l.contactTagsTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            key: const Key('contact-tag-chips'),
            spacing: 8,
            runSpacing: 4,
            children: [for (final t in tags) Chip(label: Text(t.name))],
          ),
        ),
      ],
    );
  }
}
