import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_detail_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';

Future<List<String>> _mount(WidgetTester t, Contact c) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/c',
    routes: [
      GoRoute(
        path: '/c',
        builder: (_, _) => ContactDetailScreen(contactId: c.id),
      ),
      GoRoute(
        path: '/calendar/event/new',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('stub'));
        },
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        contactRepositoryModeProvider.overrideWithValue(
          InMemoryContactRepository()..seed(c),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return visited;
}

Contact _c(String id, RelationshipCategory cat, {List<String>? hubs}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: id,
      hubs: hubs,
      relationship: ContactRelationship(category: cat),
    );

void main() {
  testWidgets('a dentist offers New appointment with the contact filled', (
    t,
  ) async {
    final visited = await _mount(t, _c('patel', RelationshipCategory.dentist));
    await t.tap(find.byKey(const Key('contact-new-appointment')));
    await t.pumpAndSettle();
    expect(visited, ['/calendar/event/new?kind=appointment&contact=patel']);
  });

  testWidgets('a friend on the Health hub offers it too', (t) async {
    await _mount(t, _c('lucy', RelationshipCategory.friend, hubs: ['health']));
    expect(find.byKey(const Key('contact-new-appointment')), findsOneWidget);
  });

  testWidgets('a plain friend does not', (t) async {
    await _mount(t, _c('pal', RelationshipCategory.friend));
    expect(find.byKey(const Key('contact-new-appointment')), findsNothing);
  });
}
