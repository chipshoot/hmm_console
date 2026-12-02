import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/navigation/route_names.dart';
import '../../../../core/settings/settings_controller.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../notes/states/note_selection.dart' show kNotesSidebarBreakpoint;
import '../../data/i_contact_repository.dart';
import '../../domain/contact_filter.dart';
import '../../domain/contact_groups.dart';
import '../../domain/contact_sort.dart';
import '../../domain/entities/contact.dart';
import '../../states/contact_duplicates_state.dart';
import '../../states/contact_list_entries.dart';
import '../../states/contact_tags_state.dart';
import '../contact_labels.dart';
import '../widgets/contact_tile.dart';
import '../widgets/contacts_sidebar.dart';

/// The address book: searchable, filtered by a sidebar (All, the built-in
/// groups and health roles, tags) that is a drawer on phones and docked on
/// wide screens, like Notes.
class ContactsListScreen extends ConsumerStatefulWidget {
  const ContactsListScreen({
    super.key,
    this.initialFilter = const AllContacts(),
  });

  /// From a `/contacts?group=|role=|tag=` link, e.g. the Health hub's "All".
  final ContactFilter initialFilter;

  @override
  ConsumerState<ContactsListScreen> createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends ConsumerState<ContactsListScreen> {
  final _scaffold = GlobalKey<ScaffoldState>();
  String _query = '';
  late ContactFilter _filter = widget.initialFilter;

  void _add() => context.pushNamed(RouterNames.contactCreate.name);

  List<String> Function(String) _tagsOf(Map<String, List<dynamic>>? byId) =>
      (id) => [for (final t in byId?[id] ?? const []) t.name as String];

  String _filterName(AppLocalizations l) => switch (_filter) {
    AllContacts() => l.contactsAll,
    GroupFilter(:final group) => contactGroupLabel(group, l),
    RoleFilter(:final role) => relationshipLabel(role, l),
    TagFilter(:final name) => name,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(contactListEntriesProvider);
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    final hidden = ref.watch(contactsSidebarHiddenProvider);
    final tagsById = switch (ref.watch(contactTagsProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final tagsOf = _tagsOf(tagsById);

    return LayoutBuilder(
      builder: (context, constraints) {
        final dockable = constraints.maxWidth >= kNotesSidebarBreakpoint;
        final docked = dockable && !hidden;
        final contacts = async.value?.map((e) => e.contact).toList() ?? [];

        Widget sidebar({required bool inDrawer}) => ContactsSidebar(
          contacts: contacts,
          tagsOf: tagsOf,
          filter: _filter,
          onSelect: (f) {
            setState(() => _filter = f);
            if (inDrawer) Navigator.of(context).maybePop();
          },
          onManageTags: () => context.push('/notes/tags'),
        );

        return Scaffold(
          key: _scaffold,
          drawer: docked
              ? null
              : Drawer(child: SafeArea(child: sidebar(inDrawer: true))),
          appBar: AppBar(
            title: Text(l.contactsTitle),
            actions: [
              HmmIconButton(
                key: const Key('contacts-sidebar-toggle'),
                icon: Icons.filter_list,
                tooltip: l.contactsFilterTooltip,
                onPressed: () {
                  if (dockable) {
                    ref
                        .read(settingsProvider.notifier)
                        .setContactsSidebarHidden(!hidden);
                  } else {
                    _scaffold.currentState?.openDrawer();
                  }
                },
              ),
              // FAB is the Android primary action; iOS gets a top-bar add.
              if (isApple)
                HmmIconButton(
                  icon: Icons.add,
                  tooltip: l.contactAddTooltip,
                  onPressed: _add,
                ),
              const HelpButton(helpId: HelpId.contacts),
            ],
          ),
          floatingActionButton: isApple
              ? null
              : FloatingActionButton(
                  tooltip: l.contactAddTooltip,
                  onPressed: _add,
                  child: const Icon(Icons.add),
                ),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (docked) ...[
                SizedBox(width: 280, child: sidebar(inDrawer: false)),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: _list(l, async, tagsOf)),
            ],
          ),
        );
      },
    );
  }

  Widget _list(
    AppLocalizations l,
    AsyncValue<List<ContactListEntry>> async,
    List<String> Function(String) tagsOf,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l.contactsSearchHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            // Raw: matchesSearch normalizes (case, accents, whitespace).
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        const _DuplicatesBanner(),
        if (_filter is! AllContacts)
          Container(
            key: const Key('contacts-filter-bar'),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsetsDirectional.only(start: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(child: Text(l.contactsShowing(_filterName(l)))),
                TextButton(
                  key: const Key('contacts-filter-clear'),
                  onPressed: () =>
                      setState(() => _filter = const AllContacts()),
                  child: Text(l.contactsClearFilter),
                ),
              ],
            ),
          ),
        Expanded(
          child: async.when(
            loading: () =>
                const Center(child: CircularProgressIndicator.adaptive()),
            error: (e, _) {
              if (!isContactsCloudApiUnavailable(e)) {
                // Type only: the error text can quote stored contact data.
                debugPrint('Contacts failed to load (${e.runtimeType})');
              }
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    isContactsCloudApiUnavailable(e)
                        ? l.contactsCloudApiUnavailable
                        : l.contactsLoadFailed,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
            data: (all) => _body(l, all, tagsOf),
          ),
        ),
      ],
    );
  }

  /// [all] arrives sorted ("Me" first, then the sort key), so filtering and
  /// grouping below keep that order.
  Widget _body(
    AppLocalizations l,
    List<ContactListEntry> all,
    List<String> Function(String) tagsOf,
  ) {
    final shown = [
      for (final e in all)
        if ((_query.trim().isEmpty ||
                matchesSearch(e.contact, e.terms, _query)) &&
            contactMatches(e.contact, _filter, tags: tagsOf(e.contact.id)))
          e.contact,
    ];
    if (shown.isEmpty) {
      return Center(child: Text(l.contactsEmpty));
    }
    // Health providers read best by role; everything else by group.
    final byRole =
        _filter == const GroupFilter(ContactGroup.health) ||
        _filter is RoleFilter;
    final sections = byRole
        ? [
            for (final r in healthRoles)
              (
                relationshipLabel(r, l),
                shown.where((c) => c.relationship.category == r),
              ),
          ]
        : [
            for (final g in ContactGroup.values)
              (
                contactGroupLabel(g, l),
                shown.where((c) => groupOf(c.relationship.category) == g),
              ),
          ];
    final theme = Theme.of(context);
    return ListView(
      children: [
        for (final (title, members) in sections)
          if (members.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final Contact c in members)
              ContactTile(
                contact: c,
                onTap: () => context.pushNamed(
                  RouterNames.contactDetail.name,
                  pathParameters: {'id': c.id},
                ),
              ),
          ],
      ],
    );
  }
}

/// "N possible duplicates · Review", shown only when there are some.
class _DuplicatesBanner extends ConsumerWidget {
  const _DuplicatesBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(duplicatePairsProvider).value?.length ?? 0;
    if (n == 0) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          key: const Key('contacts-dup-banner'),
          dense: true,
          leading: Icon(
            Icons.people_outline,
            color: scheme.onTertiaryContainer,
          ),
          title: Text(
            l.contactsDupBanner(n),
            style: TextStyle(color: scheme.onTertiaryContainer),
          ),
          trailing: Icon(
            Icons.chevron_right,
            color: scheme.onTertiaryContainer,
          ),
          onTap: () => context.push('/contacts/duplicates'),
        ),
      ),
    );
  }
}
