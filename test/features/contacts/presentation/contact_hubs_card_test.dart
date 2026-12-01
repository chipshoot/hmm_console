import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_hubs.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_detail_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';

Contact _c(String id, RelationshipCategory cat) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: id,
  relationship: ContactRelationship(category: cat),
);

Future<InMemoryContactRepository> _mount(WidgetTester t, Contact c) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final repo = InMemoryContactRepository()..seed(c);
  await t.pumpWidget(
    ProviderScope(
      overrides: [contactRepositoryModeProvider.overrideWithValue(repo)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ContactDetailScreen(contactId: c.id),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('every contact has On hubs; a friend can join the Health hub', (
    t,
  ) async {
    final repo = await _mount(t, _c('lucy', RelationshipCategory.friend));
    expect(find.byKey(const Key('contact-hubs-card')), findsOneWidget);
    final sw = find.byKey(const Key('contact-hub-health'));
    expect(find.text('Health hub'), findsOneWidget);
    await t.tap(sw);
    await t.pumpAndSettle();
    expect((await repo.getContact('lucy'))!.hubs, ['health']);
  });

  testWidgets('a doctor starts on the hub and can be taken off', (t) async {
    final repo = await _mount(t, _c('li', RelationshipCategory.doctor));
    await t.tap(find.byKey(const Key('contact-hub-health')));
    await t.pumpAndSettle();
    expect(isOnHub((await repo.getContact('li'))!, 'health'), isFalse);
  });

  testWidgets('no current/former controls any more', (t) async {
    await _mount(t, _c('li', RelationshipCategory.doctor));
    expect(find.byKey(const Key('contact-health-card')), findsNothing);
    expect(find.textContaining('Make current'), findsNothing);
    expect(find.text('Mark as former'), findsNothing);
  });
}
