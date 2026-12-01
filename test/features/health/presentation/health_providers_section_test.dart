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
  bool? current,
  bool? onHub,
}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: name,
  phones: [ContactPhone(label: 'work', number: '416-555-01${id.length}0')],
  addresses: const [ContactAddress(label: 'work', value: '1 Main St')],
  relationship: ContactRelationship(
    category: cat,
    healthCurrent: current,
    showOnHealthHub: onHub,
  ),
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
        _c('patel', 'Priya Patel', RelationshipCategory.dentist, onHub: false),
        _c('chen', 'Robert Chen', RelationshipCategory.doctor, current: false),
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

  testWidgets('no providers: the empty row leads to Contacts', (t) async {
    final (visited, _) = await _mount(t, () => _repo(const []));
    await t.tap(find.byKey(const Key('health-providers-empty')));
    await t.pumpAndSettle();
    expect(visited, ['/contacts?group=health']);
  });

  testWidgets('Cloud API mode: the section says unavailable', (t) async {
    await _mount(t, () => throw ContactsCloudApiUnavailable());
    expect(
      find.byKey(const Key('health-providers-unavailable')),
      findsOneWidget,
    );
  });
}
