import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/cheatsheet/data/cheatsheet_launcher.dart';
import 'package:hmm_console/features/cheatsheet/domain/entities/cheatsheet_source.dart';
import 'package:hmm_console/features/contacts/data/i_contact_repository.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';
import 'package:hmm_console/features/health/presentation/widgets/health_providers_section.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../../contacts/data/contact_repository_fakes.dart';

Contact _c(
  String id,
  String name,
  RelationshipCategory cat, {
  List<String>? hubs,
}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: name,
  phones: [ContactPhone(label: 'work', number: '416-555-01${id.length}0')],
  addresses: const [ContactAddress(label: 'work', value: '1 Main St')],
  hubs: hubs,
  relationship: ContactRelationship(category: cat),
);

Future<(List<String>, List<(ValueAction, String)>)> _mount(
  WidgetTester t,
  IContactRepository Function() repo,
) async {
  final visited = <String>[];
  final launched = <(ValueAction, String)>[];
  GoRoute stub(String p) => GoRoute(
    path: p,
    builder: (_, s) {
      visited.add(s.uri.toString());
      return const Scaffold(body: Text('stub'));
    },
  );
  final router = GoRouter(
    initialLocation: '/h',
    routes: [
      GoRoute(
        path: '/h',
        builder: (_, _) => Scaffold(
          body: ListView(children: const [HealthProvidersSection()]),
        ),
      ),
      GoRoute(
        path: '/contacts',
        name: 'contacts',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('stub'));
        },
        routes: [
          GoRoute(
            path: ':id',
            name: 'contactDetail',
            builder: (_, s) {
              visited.add(s.uri.toString());
              return const Scaffold(body: Text('stub'));
            },
          ),
        ],
      ),
      stub('/unused'),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        contactRepositoryModeProvider.overrideWith((ref) => repo()),
        launchActionProvider.overrideWithValue((a, v) async {
          launched.add((a, v));
        }),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return (visited, launched);
}

InMemoryContactRepository _repo(List<Contact> cs) {
  final r = InMemoryContactRepository();
  for (final c in cs) {
    r.seed(c);
  }
  return r;
}

void main() {
  testWidgets('only current providers marked for the hub, in role order', (
    t,
  ) async {
    await _mount(
      t,
      () => _repo([
        _c('rx', 'Main Pharmacy', RelationshipCategory.pharmacy),
        _c('li', 'Amy Li', RelationshipCategory.doctor),
        _c('patel', 'Priya Patel', RelationshipCategory.dentist, hubs: []),
        _c('chen', 'Robert Chen', RelationshipCategory.doctor, hubs: []),
        _c('f', 'Lucy Park', RelationshipCategory.friend),
      ]),
    );
    expect(find.byKey(const Key('health-provider-li')), findsOneWidget);
    expect(find.byKey(const Key('health-provider-rx')), findsOneWidget);
    expect(find.byKey(const Key('health-provider-patel')), findsNothing);
    expect(find.byKey(const Key('health-provider-chen')), findsNothing);
    expect(find.byKey(const Key('health-provider-f')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('health-provider-li')),
        matching: find.text('Family doctor'),
      ),
      findsOneWidget,
    );
    expect(
      t.getTopLeft(find.byKey(const Key('health-provider-li'))).dy,
      lessThan(t.getTopLeft(find.byKey(const Key('health-provider-rx'))).dy),
    );
  });

  testWidgets('tap opens the contact; hold and All open Health in Contacts', (
    t,
  ) async {
    final (visited, launched) = await _mount(
      t,
      () => _repo([_c('li', 'Amy Li', RelationshipCategory.doctor)]),
    );
    await t.tap(find.byKey(const Key('health-provider-call-li')));
    await t.pump();
    expect(launched.single.$1, ValueAction.call);
    await t.tap(find.byKey(const Key('health-provider-directions-li')));
    await t.pump();
    expect(launched.last, (ValueAction.map, '1 Main St'));

    await t.tap(find.byKey(const Key('health-provider-li')));
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('stub'))).pop();
    await t.pumpAndSettle();
    await t.longPress(find.byKey(const Key('health-provider-li')));
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('stub'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-providers-all')));
    await t.pumpAndSettle();
    expect(visited, [
      '/contacts/li',
      '/contacts?group=health',
      '/contacts?group=health',
    ]);
  });

  testWidgets('no providers: the empty row opens the picker', (t) async {
    await _mount(
      t,
      () => _repo([_c('f', 'Lucy Park', RelationshipCategory.friend)]),
    );
    await t.tap(find.byKey(const Key('health-providers-empty')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('hub-picker-f')), findsOneWidget);
  });

  testWidgets('a friend on the hub shows after the providers', (t) async {
    await _mount(
      t,
      () => _repo([
        _c('f', 'Lucy Park', RelationshipCategory.friend, hubs: ['health']),
        _c('li', 'Amy Li', RelationshipCategory.doctor),
      ]),
    );
    final friend = find.byKey(const Key('health-provider-f'));
    expect(friend, findsOneWidget);
    expect(
      t.getTopLeft(find.byKey(const Key('health-provider-li'))).dy,
      lessThan(t.getTopLeft(friend).dy),
    );
    expect(
      find.descendant(of: friend, matching: find.text('Friend')),
      findsOneWidget,
    );
  });

  testWidgets('+ Add lists only contacts not on the hub, providers first', (
    t,
  ) async {
    final repo = _repo([
      _c('li', 'Amy Li', RelationshipCategory.doctor),
      _c('patel', 'Priya Patel', RelationshipCategory.dentist, hubs: []),
      _c('f', 'Lucy Park', RelationshipCategory.friend),
    ]);
    await _mount(t, () => repo);
    await t.tap(find.byKey(const Key('health-providers-add')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('hub-picker-li')), findsNothing);
    final patel = find.byKey(const Key('hub-picker-patel'));
    final lucy = find.byKey(const Key('hub-picker-f'));
    expect(patel, findsOneWidget);
    expect(lucy, findsOneWidget);
    expect(t.getTopLeft(patel).dy, lessThan(t.getTopLeft(lucy).dy));

    await t.tap(lucy);
    await t.pumpAndSettle();
    expect((await repo.getContact('f'))!.hubs, ['health']);
    expect(find.byKey(const Key('health-provider-f')), findsOneWidget);
  });

  testWidgets('Cloud API mode: the section says unavailable', (t) async {
    await _mount(t, () => throw ContactsCloudApiUnavailable());
    expect(
      find.byKey(const Key('health-providers-unavailable')),
      findsOneWidget,
    );
  });

  testWidgets('a load failure says so instead of an empty section', (t) async {
    await _mount(t, () => throw StateError('database locked'));
    expect(find.byKey(const Key('health-providers-failed')), findsOneWidget);
    expect(find.text("Couldn't load providers"), findsOneWidget);
    expect(find.byKey(const Key('health-providers-empty')), findsNothing);
  });

  testWidgets('a failed add says so and keeps the picker open', (t) async {
    final repo = _repo([_c('f', 'Lucy Park', RelationshipCategory.friend)]);
    await _mount(t, () => repo);
    await t.tap(find.byKey(const Key('health-providers-add')));
    await t.pumpAndSettle();
    repo.throwOnSave = StateError('disk full');
    await t.tap(find.byKey(const Key('hub-picker-f')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't update the hub"), findsOneWidget);
    expect(find.byKey(const Key('hub-picker-f')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
