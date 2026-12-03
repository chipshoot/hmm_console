import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_health_case_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/notes_list_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a note under the Health anchor or a case lists under Health, even with '
      'no health card', () async {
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
    container.listen(notesListStateProvider, (_, _) {});

    final anchor = await container.read(healthAnchorProvider.future);
    final kase = await container
        .read(localHealthCaseRepositoryProvider)
        .createCase(
          HealthCase(title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
          anchorId: anchor.id,
        );
    final general = await db
        .into(db.noteCatalogs)
        .insert(NoteCatalogsCompanion.insert(name: 'General', schema: '{}'));
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            subject: 'Changed family doctor',
            authorId: author.id,
            catalogId: Value(general),
            parentNoteId: Value(anchor.id),
          ),
        );
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            subject: 'Blood test form',
            authorId: author.id,
            catalogId: Value(general),
            parentNoteId: Value(kase.id),
          ),
        );

    await Future<void>.delayed(const Duration(milliseconds: 50));
    final data = await container.read(notesListStateProvider.future);
    final bySubject = {for (final n in data.all) n.subject: n};
    expect(
      data.effectiveDomain(bySubject['Changed family doctor']!),
      'HealthMan',
    );
    expect(data.effectiveDomain(bySubject['Blood test form']!), 'HealthMan');
    expect(data.effectiveDomain(bySubject['Annual exam 2026']!), 'HealthMan');
  });

  test('a synced Health note lists under Health on a device that has never '
      'opened the Health hub (no health catalog there yet)', () async {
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
    container.listen(notesListStateProvider, (_, _) {});

    // What sync brings: the anchor (in the anchor catalog) and a General
    // note under it. No Hmm.HealthMan.* catalog exists on this device.
    final anchorCatalog = await db
        .into(db.noteCatalogs)
        .insert(
          NoteCatalogsCompanion.insert(
            name: kSubsystemAnchorCatalogName,
            schema: '{}',
          ),
        );
    final anchorId = await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            subject: 'Health',
            authorId: author.id,
            catalogId: Value(anchorCatalog),
            uuid: Value(subsystemAnchorUuid('health')),
          ),
        );
    final general = await db
        .into(db.noteCatalogs)
        .insert(NoteCatalogsCompanion.insert(name: 'General', schema: '{}'));
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            subject: 'Changed family doctor',
            authorId: author.id,
            catalogId: Value(general),
            parentNoteId: Value(anchorId),
          ),
        );

    await Future<void>.delayed(const Duration(milliseconds: 50));
    final data = await container.read(notesListStateProvider.future);
    final note = data.all.firstWhere(
      (n) => n.subject == 'Changed family doctor',
    );
    expect(data.effectiveDomain(note), 'HealthMan');
    expect(data.countsByDomain['HealthMan'], 1);
  });
}
