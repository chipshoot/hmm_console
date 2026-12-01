import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_tag_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_detail_screen.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_edit_screen.dart';
import 'package:hmm_console/features/contacts/states/contact_tags_state.dart';
import 'package:hmm_console/features/notes/presentation/widgets/note_tag_field.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';

class _Tags implements ITagRepository {
  _Tags([this.byNote = const {}]);
  final Map<int, List<NoteTagLabel>> byNote;
  final set = <(int, Set<int>)>[];
  final ensured = <String>[];
  int _next = 100;
  @override
  Stream<Map<int, List<NoteTagLabel>>> watchNoteTags() => Stream.value(byNote);
  @override
  Stream<Map<int, String>> watchLiveTagNames() => Stream.value(const {});
  @override
  Future<Tag> ensureTag(String name) async {
    ensured.add(name);
    return Tag(
      id: _next++,
      name: name,
      isActivated: true,
      lastModified: DateTime(2026),
    );
  }

  @override
  Future<void> setNoteTags(int noteId, Set<int> tagIds) async =>
      set.add((noteId, tagIds));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Tags that never arrive: the store is still loading.
class _SlowTags extends _Tags {
  @override
  Stream<Map<int, List<NoteTagLabel>>> watchNoteTags() => const Stream.empty();
}

class _NoNoteRepo extends InMemoryContactRepository {
  @override
  Future<int?> noteIdFor(String contactId) async => null;
  @override
  Future<Map<String, int>> noteIdsByContactId() async => const {};
}

const _amy = Contact(
  id: 'a1',
  contactType: ContactType.person,
  firstName: 'Amy',
);

Widget _app(List<Override> overrides, Widget home) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Navigator(
      pages: [
        const MaterialPage(child: Scaffold(body: Text('previous'))),
        MaterialPage(child: home),
      ],
      onDidRemovePage: (_) {},
    ),
  ),
);

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(1000, 3200);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

Future<void> _addTag(WidgetTester t, String name) async {
  final field = find.descendant(
    of: find.byKey(const Key('contact-tags')),
    matching: find.byType(TextField),
  );
  await t.ensureVisible(field);
  await t.enterText(field, name);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pumpAndSettle();
}

void main() {
  test('saveContactTags ensures each tag and sets them on the note', () async {
    final repo = InMemoryContactRepository()..seed(_amy);
    final tags = _Tags();
    await saveContactTags(
      contacts: repo,
      tags: tags,
      contactId: 'a1',
      names: ['Co-worker', 'Kids'],
    );
    expect(tags.ensured, ['Co-worker', 'Kids']);
    expect(tags.set.single.$1, await repo.noteIdFor('a1'));
    expect(tags.set.single.$2, {100, 101});
  });

  test('saveContactTags throws ContactNoteMissing with no note', () async {
    expect(
      () => saveContactTags(
        contacts: _NoNoteRepo()..seed(_amy),
        tags: _Tags(),
        contactId: 'a1',
        names: ['Kids'],
      ),
      throwsA(isA<ContactNoteMissing>()),
    );
  });

  testWidgets('the contact page shows its tags', (t) async {
    final repo = InMemoryContactRepository()..seed(_amy);
    final noteId = (await repo.noteIdFor('a1'))!;
    await t.pumpWidget(
      _app([
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(
          _Tags({
            noteId: [(id: 1, name: 'Co-worker')],
          }),
        ),
      ], const ContactDetailScreen(contactId: 'a1')),
    );
    await t.pumpAndSettle();
    expect(find.text('Co-worker'), findsOneWidget);
  });

  testWidgets('a new contact saves, then its tags go on its note', (t) async {
    _tall(t);
    final repo = InMemoryContactRepository();
    final tags = _Tags();
    await t.pumpWidget(
      _app([
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(tags),
      ], const ContactEditScreen()),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('contact-first-name')), 'Sara');
    await _addTag(t, 'Co-worker');
    await t.tap(find.byKey(const Key('contact-save')));
    await t.pumpAndSettle();
    final saved = (await repo.getContacts()).single;
    expect(tags.ensured, ['Co-worker']);
    expect(tags.set.single.$1, await repo.noteIdFor(saved.id));
    expect(find.text('previous'), findsOneWidget);
  });

  testWidgets('editing only the tags of a contact saves them', (t) async {
    _tall(t);
    final repo = InMemoryContactRepository()..seed(_amy);
    final tags = _Tags();
    await t.pumpWidget(
      _app([
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(tags),
      ], const ContactEditScreen(contactId: 'a1')),
    );
    await t.pumpAndSettle();
    await _addTag(t, 'Kids');
    await t.tap(find.byKey(const Key('contact-save')));
    await t.pumpAndSettle();
    expect(tags.set.single.$2, isNotEmpty);
  });

  testWidgets('no note for the contact: a message, never a crash', (t) async {
    _tall(t);
    final repo = _NoNoteRepo()..seed(_amy);
    await t.pumpWidget(
      _app([
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(_Tags()),
      ], const ContactEditScreen(contactId: 'a1')),
    );
    await t.pumpAndSettle();
    await _addTag(t, 'Kids');
    await t.tap(find.byKey(const Key('contact-save')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't save the tags"), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('tags still loading: the field is locked, so none are lost', (
    t,
  ) async {
    _tall(t);
    final repo = InMemoryContactRepository()..seed(_amy);
    await t.pumpWidget(
      _app([
        contactRepositoryModeProvider.overrideWithValue(repo),
        tagRepositoryProvider.overrideWithValue(_SlowTags()),
      ], const ContactEditScreen(contactId: 'a1')),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(t.widget<NoteTagField>(find.byType(NoteTagField)).enabled, isFalse);
  });
}
