import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_tag_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/navigation/contact_routes.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_duplicates.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/settings/presentation/widgets/profile_row.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calendar/support/fake_calendar_repository.dart';
import '../data/contact_repository_fakes.dart';

class _Mode extends DataModeNotifier {
  @override
  DataMode build() => DataMode.local;
}

class _Tags implements ITagRepository {
  @override
  Stream<Map<int, List<NoteTagLabel>>> watchNoteTags() => Stream.value({});
  @override
  Future<List<Tag>> getTagsForNote(int noteId) async => [];
  @override
  Future<void> setNoteTags(int noteId, Set<int> tagIds) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Contact _c(String id, String first, {String? company, bool self = false}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: first,
      lastName: 'Li',
      company: company,
      isSelf: self,
    );

Future<(GoRouter, InMemoryContactRepository)> _mount(
  WidgetTester t,
  List<Contact> seed, {
  String at = '/contacts',
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(400, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = InMemoryContactRepository();
  for (final c in seed) {
    repo.seed(c);
  }
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: ProfileRow()),
      ),
      ...contactRoutes,
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dataModeProvider.overrideWith(_Mode.new),
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(_Tags()),
        calendarRepositoryProvider.overrideWithValue(FakeCalendarRepository()),
      ],
      child: MaterialApp.router(
        theme: ThemeData(platform: TargetPlatform.android),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await t.pumpAndSettle();
  return (router, repo);
}

void main() {
  testWidgets('no duplicates: no banner', (t) async {
    await _mount(t, [_c('a', 'Amy'), _c('b', 'Bob')]);
    expect(find.byKey(const Key('contacts-dup-banner')), findsNothing);
  });

  testWidgets('banner opens Duplicates, which lists the pair', (t) async {
    await _mount(t, [_c('a', 'Amy'), _c('b', 'Amy')]);
    expect(find.byKey(const Key('contacts-dup-banner')), findsOneWidget);
    await t.tap(find.byKey(const Key('contacts-dup-banner')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('contact-dup-a-b')), findsOneWidget);
    expect(find.text('Same name'), findsOneWidget);
  });

  testWidgets('merge with the other company picked', (t) async {
    final (_, repo) = await _mount(t, [
      _c('a', 'Amy', company: 'Acme'),
      _c('b', 'Amy', company: 'Beta Corp'),
    ], at: '/contacts/duplicates');
    await t.tap(find.byKey(const Key('contact-dup-a-b')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('contact-merge-field-company-dropped')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('contact-merge-do')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('contact-dup-empty')), findsOneWidget);
    final live = await repo.getContacts();
    expect(live, hasLength(1));
    expect(live.single.company, 'Beta Corp');
    final dropped = (await repo.getContact(live.single.id == 'a' ? 'b' : 'a'))!;
    expect(dropped.isActivated, isFalse);
    expect(dropped.mergedInto, live.single.id);
  });

  testWidgets('not the same person: the pair is gone for good', (t) async {
    final (_, repo) = await _mount(t, [
      _c('a', 'Amy'),
      _c('b', 'Amy'),
    ], at: '/contacts/duplicates');
    await t.tap(find.byKey(const Key('contact-dup-a-b')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('contact-merge-not-same')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('contact-dup-empty')), findsOneWidget);
    expect(findDuplicatePairs(await repo.getContactsRaw()), isEmpty);
  });

  testWidgets('two "me": the profile row says so, and merging clears it', (
    t,
  ) async {
    final (_, repo) = await _mount(t, [
      _c('a', 'Ada', self: true),
      _c('b', 'Ada', self: true),
    ], at: '/');
    expect(
      find.text('Two contacts are marked as you · Review'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('settings-profile')));
    await t.pumpAndSettle();
    // Two "me" can't be different people.
    expect(find.byKey(const Key('contact-merge-not-same')), findsNothing);
    await t.tap(find.byKey(const Key('contact-merge-do')));
    await t.pumpAndSettle();
    final live = await repo.getContacts();
    expect(live, hasLength(1));
    expect(live.single.isSelf, isTrue);
    expect(find.text('Two contacts are marked as you · Review'), findsNothing);
  });

  testWidgets('a link to a merged contact opens the kept one', (t) async {
    await _mount(t, [
      _c('a', 'Amy', company: 'Acme'),
      _c('b', 'Old').withMergedInto('a').copyWith(isActivated: false),
    ], at: '/contacts/b');
    expect(find.text('Acme'), findsWidgets);
    expect(find.text('Old Li'), findsNothing);
  });
}
