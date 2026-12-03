import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/features/notes/states/mutate_note_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('attachedNotesProvider lists General notes under a parent', () async {
    SharedPreferences.setMockInitialValues({});
    final db = HmmDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.authors).insert(AuthorsCompanion.insert(accountName: 't'));
    final author = await db.select(db.authors).getSingle();
    final container = ProviderContainer(
      overrides: [
        hmmDatabaseProvider.overrideWithValue(db),
        localHmmNoteRepositoryProvider.overrideWithValue(
          LocalHmmNoteRepository(db, () async => author),
        ),
      ],
    );
    addTearDown(container.dispose);

    final parentId = await db
        .into(db.notes)
        .insert(NotesCompanion.insert(subject: 'parent', authorId: 1));
    await container
        .read(mutateNoteProvider)
        .createGeneral(subject: 'attached', parentNoteId: parentId);
    await container.read(mutateNoteProvider).createGeneral(subject: 'free');

    final attached = await container.read(
      attachedNotesProvider(parentId).future,
    );
    expect(attached.map((n) => n.subject), ['attached']);
  });

  test(
    'a watched list refreshes when a note is moved or deleted elsewhere',
    () async {
      SharedPreferences.setMockInitialValues({});
      final db = HmmDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.authors)
          .insert(AuthorsCompanion.insert(accountName: 't'));
      final author = await db.select(db.authors).getSingle();
      final repo = LocalHmmNoteRepository(db, () async => author);
      final container = ProviderContainer(
        overrides: [
          hmmDatabaseProvider.overrideWithValue(db),
          localHmmNoteRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final parentId = await db
          .into(db.notes)
          .insert(NotesCompanion.insert(subject: 'case', authorId: 1));
      final mutate = container.read(mutateNoteProvider);
      final a = await mutate.createGeneral(
        subject: 'a',
        parentNoteId: parentId,
      );
      final b = await mutate.createGeneral(
        subject: 'b',
        parentNoteId: parentId,
      );

      // The hub stays alive under note detail, so it keeps watching.
      final sub = container.listen(attachedNotesProvider(parentId), (_, _) {});
      addTearDown(sub.close);
      Future<int?> count() async {
        for (var i = 0; i < 50; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          final v = container.read(attachedNotesProvider(parentId));
          if (v.hasValue && !v.isLoading) return v.value!.length;
        }
        return null;
      }

      expect(await count(), 2);
      await repo.deleteNote(a.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await count(), 1);
      await repo.setParentNote(b.id, null);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await count(), 0);
    },
  );
}
