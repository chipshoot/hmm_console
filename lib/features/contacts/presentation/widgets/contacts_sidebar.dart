import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/contact_filter.dart';
import '../../domain/contact_groups.dart';
import '../../domain/entities/contact.dart';
import '../contact_labels.dart';

/// The Contacts filter panel, like the Notes sidebar: All contacts, the
/// built-in groups (health roles under Health providers, with Show former),
/// then the tags used on contacts. Each entry shows its count.
class ContactsSidebar extends StatelessWidget {
  const ContactsSidebar({
    super.key,
    required this.contacts,
    required this.tagsOf,
    required this.filter,
    required this.showFormer,
    required this.onSelect,
    required this.onShowFormerChanged,
    required this.onManageTags,
  });

  final List<Contact> contacts;
  final List<String> Function(String contactId) tagsOf;
  final ContactFilter filter;
  final bool showFormer;
  final ValueChanged<ContactFilter> onSelect;
  final ValueChanged<bool> onShowFormerChanged;
  final VoidCallback onManageTags;

  int _count(ContactFilter f) => contacts
      .where(
        (c) => contactMatches(c, f, showFormer: showFormer, tags: tagsOf(c.id)),
      )
      .length;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final roles = [
      for (final r in healthRoles)
        if (contacts.any((c) => c.relationship.category == r)) r,
    ];
    final tagNames = {for (final c in contacts) ...tagsOf(c.id)}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );

    Widget entry(
      String key,
      ContactFilter f,
      String label, {
      IconData? icon,
      bool indent = false,
    }) => ListTile(
      key: Key(key),
      dense: true,
      selected: f == filter,
      contentPadding: EdgeInsetsDirectional.only(
        start: indent ? 44 : 20,
        end: 16,
      ),
      leading: icon == null ? null : Icon(icon, size: 20),
      title: Text(label),
      trailing: Text('${_count(f)}'),
      onTap: () => onSelect(f),
    );

    return ListView(
      children: [
        entry(
          'contacts-sidebar-all',
          const AllContacts(),
          l.contactsAll,
          icon: Icons.people_outline,
        ),
        header(l.contactsGroups),
        for (final g in ContactGroup.values) ...[
          entry(
            'contacts-sidebar-group-${g.name}',
            GroupFilter(g),
            contactGroupLabel(g, l),
            icon: switch (g) {
              ContactGroup.family => Icons.family_restroom,
              ContactGroup.health => Icons.medical_services_outlined,
              ContactGroup.insurance => Icons.shield_outlined,
              ContactGroup.friends => Icons.emoji_people,
              ContactGroup.other => Icons.person_outline,
            },
          ),
          if (g == ContactGroup.health) ...[
            for (final r in roles)
              entry(
                'contacts-sidebar-role-${r.name}',
                RoleFilter(r),
                relationshipLabel(r, l),
                indent: true,
              ),
            SwitchListTile.adaptive(
              key: const Key('contacts-show-former'),
              dense: true,
              contentPadding: const EdgeInsetsDirectional.only(
                start: 44,
                end: 8,
              ),
              title: Text(l.contactsShowFormer),
              value: showFormer,
              onChanged: onShowFormerChanged,
            ),
          ],
        ],
        if (tagNames.isNotEmpty) ...[
          header(l.contactsTags),
          for (final t in tagNames)
            entry(
              'contacts-sidebar-tag-$t',
              TagFilter(t),
              t,
              icon: Icons.sell_outlined,
            ),
        ],
        ListTile(
          dense: true,
          contentPadding: const EdgeInsetsDirectional.only(start: 20, end: 16),
          leading: const Icon(Icons.edit_note, size: 20),
          title: Text(l.contactsManageTags),
          onTap: onManageTags,
        ),
      ],
    );
  }
}
