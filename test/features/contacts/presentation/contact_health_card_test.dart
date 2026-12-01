import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_detail_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';

Contact _p(String id, RelationshipCategory cat, {bool? current}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: id,
  relationship: ContactRelationship(
    category: cat,
    healthCurrent: current,
    healthStatusSince: DateTime(2025, 9, 1),
  ),
);

Future<InMemoryContactRepository> _mount(
  WidgetTester t,
  String id,
  List<Contact> seed,
) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final repo = InMemoryContactRepository();
  for (final c in seed) {
    repo.seed(c);
  }
  await t.pumpWidget(
    ProviderScope(
      overrides: [contactRepositoryModeProvider.overrideWithValue(repo)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ContactDetailScreen(contactId: id),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('a current family doctor: role, status, switch, Mark as former', (
    t,
  ) async {
    await _mount(t, 'li', [_p('li', RelationshipCategory.doctor)]);
    expect(find.byKey(const Key('contact-health-card')), findsOneWidget);
    expect(find.textContaining('Current · since'), findsOneWidget);
    expect(find.byKey(const Key('contact-health-show-on-hub')), findsOneWidget);
    expect(find.byKey(const Key('contact-health-mark-former')), findsOneWidget);
  });

  testWidgets('a former one offers Make current family doctor', (t) async {
    await _mount(t, 'chen', [
      _p('chen', RelationshipCategory.doctor, current: false),
    ]);
    expect(find.textContaining('Former · until'), findsOneWidget);
    expect(find.text('Make current family doctor'), findsOneWidget);
    expect(find.byKey(const Key('contact-health-show-on-hub')), findsNothing);
  });

  testWidgets('a friend has no Health card', (t) async {
    await _mount(t, 'f', [_p('f', RelationshipCategory.friend)]);
    expect(find.byKey(const Key('contact-health-card')), findsNothing);
  });

  testWidgets('Mark as former can be undone', (t) async {
    final repo = await _mount(t, 'li', [_p('li', RelationshipCategory.doctor)]);
    await t.tap(find.byKey(const Key('contact-health-mark-former')));
    await t.pumpAndSettle();
    expect(isCurrentProvider((await repo.getContact('li'))!), isFalse);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(isCurrentProvider((await repo.getContact('li'))!), isTrue);
  });

  testWidgets('switching Show on Health hub off saves it', (t) async {
    final repo = await _mount(t, 'li', [_p('li', RelationshipCategory.doctor)]);
    await t.tap(find.byKey(const Key('contact-health-show-on-hub')));
    await t.pumpAndSettle();
    expect(showsOnHealthHub((await repo.getContact('li'))!), isFalse);
  });
}
