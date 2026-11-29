import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_links.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_detail_screen.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_edit_screen.dart';
import 'package:hmm_console/features/contacts/states/pinyin_transcriber_provider.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';
import '../fake_pinyin_transcriber.dart';

Widget _app(
  InMemoryContactRepository repo,
  Widget screen, {
  Future<bool> Function(Uri)? launcher,
}) => ProviderScope(
  overrides: [
    contactRepositoryModeProvider.overrideWithValue(repo),
    pinyinTranscriberProvider.overrideWithValue(FakePinyinTranscriber()),
    contactLauncherProvider.overrideWithValue(launcher ?? (_) async => true),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Navigator(
      pages: [
        const MaterialPage(child: Scaffold(body: Text('previous'))),
        MaterialPage(child: screen),
      ],
      onDidRemovePage: (_) {},
    ),
  ),
);

void main() {
  testWidgets('a person\'s work fields are typed and saved', (t) async {
    t.view.physicalSize = const Size(390, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = InMemoryContactRepository();
    await t.pumpWidget(_app(repo, const ContactEditScreen(contactId: null)));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('contact-first-name')), 'Bob');
    await t.enterText(
      find.byKey(const Key('contact-edit-company')),
      'Acme Inc.',
    );
    await t.enterText(find.byKey(const Key('contact-edit-job-title')), 'CTO');
    await t.enterText(find.byKey(const Key('contact-edit-department')), 'R&D');
    await t.enterText(
      find.byKey(const Key('contact-edit-website')),
      'acme.com',
    );
    await t.pump();
    await t.tap(find.byKey(const Key('contact-save')));
    await t.pumpAndSettle();
    final c = (await repo.getContacts()).single;
    expect(
      (c.company, c.jobTitle, c.department, c.website),
      ('Acme Inc.', 'CTO', 'R&D', 'acme.com'),
    );
  });

  testWidgets('detail shows the work line; the website opens', (t) async {
    final launched = <Uri>[];
    final repo = InMemoryContactRepository()
      ..seed(
        const Contact(
          id: 'b',
          contactType: ContactType.person,
          firstName: 'Bob',
          company: 'Acme Inc.',
          jobTitle: 'CTO',
          department: 'R&D',
          website: 'acme.com',
        ),
      );
    await t.pumpWidget(
      _app(
        repo,
        const ContactDetailScreen(contactId: 'b'),
        launcher: (u) async {
          launched.add(u);
          return true;
        },
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('CTO · R&D, Acme Inc.'), findsOneWidget);
    await t.tap(find.byKey(const Key('contact-website')));
    await t.pump();
    expect(launched.single.toString(), 'https://acme.com');
  });

  testWidgets('an organization shows only the website field', (t) async {
    final repo = InMemoryContactRepository()
      ..seed(
        const Contact(
          id: 'o',
          contactType: ContactType.organization,
          organizationName: 'Acme Inc.',
        ),
      );
    await t.pumpWidget(_app(repo, const ContactEditScreen(contactId: 'o')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('contact-edit-company')), findsNothing);
    expect(find.byKey(const Key('contact-edit-job-title')), findsNothing);
    expect(find.byKey(const Key('contact-edit-website')), findsOneWidget);
  });
}
