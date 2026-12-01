import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/local/local_tag_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/navigation/contact_routes.dart';
import 'package:hmm_console/core/settings/settings_controller.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/contact_repository_fakes.dart';

class _Tags implements ITagRepository {
  _Tags(this.byNote);
  final Map<int, List<NoteTagLabel>> byNote;
  @override
  Stream<Map<int, List<NoteTagLabel>>> watchNoteTags() => Stream.value(byNote);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Contact _c(String id, String name, RelationshipCategory cat, {bool? current}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: name,
      relationship: ContactRelationship(category: cat, healthCurrent: current),
    );

final _people = [
  _c('li', 'Amy Li', RelationshipCategory.doctor),
  _c('chen', 'Robert Chen', RelationshipCategory.doctor, current: false),
  _c('patel', 'Priya Patel', RelationshipCategory.dentist),
  _c('rx', 'Main Pharmacy', RelationshipCategory.pharmacy),
  _c('mum', 'Mei Fang', RelationshipCategory.parent),
  _c('sara', 'Sara Ahmed', RelationshipCategory.other),
  _c('tom', 'Tom Becker', RelationshipCategory.other),
];

Future<ProviderContainer> _mount(
  WidgetTester t, {
  double width = 400,
  String location = '/contacts',
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(width, 1400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final repo = InMemoryContactRepository();
  for (final c in _people) {
    repo.seed(c);
  }
  final ids = await repo.noteIdsByContactId();
  final tags = _Tags({
    ids['sara']!: [(id: 1, name: 'Co-worker')],
    ids['tom']!: [
      (id: 1, name: 'Co-worker'),
      (id: 2, name: 'Business partner'),
    ],
  });
  final container = ProviderContainer(
    overrides: [
      contactRepositoryModeProvider.overrideWithValue(repo),
      tagRepositoryProvider.overrideWithValue(tags),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(initialLocation: location, routes: contactRoutes);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return container;
}

Finder _entry(String key) => find.byKey(Key(key));
String _countOf(WidgetTester t, String key) => t
    .widgetList<Text>(
      find.descendant(of: _entry(key), matching: find.byType(Text)),
    )
    .last
    .data!;

void main() {
  testWidgets(
    'phone: the drawer lists All, groups, roles and tags with counts',
    (t) async {
      await _mount(t);
      await t.tap(_entry('contacts-sidebar-toggle'));
      await t.pumpAndSettle();
      expect(_entry('contacts-sidebar-all'), findsOneWidget);
      for (final g in ['family', 'health', 'insurance', 'friends', 'other']) {
        expect(_entry('contacts-sidebar-group-$g'), findsOneWidget, reason: g);
      }
      expect(_entry('contacts-sidebar-role-doctor'), findsOneWidget);
      expect(_entry('contacts-sidebar-role-dentist'), findsOneWidget);
      expect(_entry('contacts-sidebar-role-physio'), findsNothing);
      expect(_entry('contacts-sidebar-tag-Co-worker'), findsOneWidget);
      expect(_countOf(t, 'contacts-sidebar-all'), '7');
      expect(_countOf(t, 'contacts-sidebar-group-health'), '3');
      expect(_countOf(t, 'contacts-sidebar-role-doctor'), '1');
      expect(_countOf(t, 'contacts-sidebar-tag-Co-worker'), '2');

      await t.tap(
        find.descendant(
          of: _entry('contacts-show-former'),
          matching: find.byType(Switch),
        ),
      );
      await t.pumpAndSettle();
      expect(_countOf(t, 'contacts-sidebar-group-health'), '4');
      expect(_countOf(t, 'contacts-sidebar-role-doctor'), '2');
    },
  );

  testWidgets('picking a tag filters the list; Clear resets it', (t) async {
    await _mount(t);
    await t.tap(_entry('contacts-sidebar-toggle'));
    await t.pumpAndSettle();
    await t.tap(_entry('contacts-sidebar-tag-Co-worker'));
    await t.pumpAndSettle();
    expect(_entry('contacts-filter-bar'), findsOneWidget);
    expect(find.text('Sara Ahmed'), findsOneWidget);
    expect(find.text('Tom Becker'), findsOneWidget);
    expect(find.text('Amy Li'), findsNothing);
    await t.tap(_entry('contacts-filter-clear'));
    await t.pumpAndSettle();
    expect(_entry('contacts-filter-bar'), findsNothing);
    expect(find.text('Amy Li'), findsOneWidget);
  });

  testWidgets('wide: the sidebar is docked and the toggle hides it', (t) async {
    final c = await _mount(t, width: 1200);
    expect(_entry('contacts-sidebar-all'), findsOneWidget);
    await t.tap(_entry('contacts-sidebar-toggle'));
    await t.pumpAndSettle();
    expect(_entry('contacts-sidebar-all'), findsNothing);
    expect(c.read(contactsSidebarHiddenProvider), isTrue);
  });

  testWidgets('a /contacts?group=health link opens Health, grouped by role', (
    t,
  ) async {
    await _mount(t, location: '/contacts?group=health');
    expect(_entry('contacts-filter-bar'), findsOneWidget);
    expect(find.text('Mei Fang'), findsNothing);
    expect(find.text('Robert Chen'), findsNothing);
    final doctorHeader = t.getTopLeft(find.text('Family doctor').first).dy;
    final dentistHeader = t.getTopLeft(find.text('Dentist').first).dy;
    final pharmacyHeader = t.getTopLeft(find.text('Pharmacy').first).dy;
    expect(doctorHeader, lessThan(dentistHeader));
    expect(dentistHeader, lessThan(pharmacyHeader));
  });

  testWidgets('an unknown group in the link opens everyone', (t) async {
    await _mount(t, location: '/contacts?group=bogus');
    expect(_entry('contacts-filter-bar'), findsNothing);
    expect(find.text('Mei Fang'), findsOneWidget);
  });
}
