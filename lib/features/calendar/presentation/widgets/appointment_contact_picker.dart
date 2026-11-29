import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../contacts/domain/entities/contact.dart';

/// Picks one of [contacts] for an appointment: a searchable list in a
/// Cupertino popup on iOS/macOS, a bottom sheet elsewhere. Null on cancel.
Future<Contact?> showAppointmentContactPicker(
  BuildContext context,
  List<Contact> contacts,
) {
  final platform = Theme.of(context).platform;
  final apple =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  final height = MediaQuery.sizeOf(context).height * 0.7;
  final body = SizedBox(
    height: height,
    child: _ContactPickerList(contacts: contacts, apple: apple),
  );
  if (apple) {
    return showCupertinoModalPopup<Contact>(
      context: context,
      builder: (_) => Material(
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: SafeArea(top: false, child: body),
      ),
    );
  }
  return showModalBottomSheet<Contact>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SafeArea(child: body),
  );
}

class _ContactPickerList extends StatefulWidget {
  const _ContactPickerList({required this.contacts, required this.apple});

  final List<Contact> contacts;
  final bool apple;

  @override
  State<_ContactPickerList> createState() => _ContactPickerListState();
}

class _ContactPickerListState extends State<_ContactPickerList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final c in widget.contacts)
        if (c.isActivated &&
            (q.isEmpty || c.displayName.toLowerCase().contains(q)))
          c,
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: widget.apple
              ? CupertinoSearchTextField(
                  key: const Key('calendar-contact-search'),
                  placeholder: l.calendarSearchContacts,
                  onChanged: (v) => setState(() => _query = v),
                )
              : TextField(
                  key: const Key('calendar-contact-search'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l.calendarSearchContacts,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final c = shown[i];
              final phone = c.phones.isEmpty ? null : c.phones.first.number;
              return ListTile(
                key: ValueKey('calendar-contact-pick-${c.id}'),
                leading: const Icon(Icons.person_outline),
                title: Text(c.displayName),
                subtitle: phone == null ? null : Text(phone),
                onTap: () => Navigator.of(context).pop(c),
              );
            },
          ),
        ),
      ],
    );
  }
}
