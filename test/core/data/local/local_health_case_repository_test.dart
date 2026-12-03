import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/hmm_note_input.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_health_case_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';

void main() {
  late HmmDatabase db;
  late LocalHmmNoteRepository notes;
  late LocalNoteCatalogRepository catalogs;
  late LocalHealthCaseRepository repo;
  late int anchorId;

  setUp(() async {
    db = HmmDatabase(NativeDatabase.memory());
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'health-case'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    notes = LocalHmmNoteRepository(db, () async => author);
    catalogs = LocalNoteCatalogRepository(db);
    repo = LocalHealthCaseRepository(notes, catalogs);
    final anchorCatalog = await catalogs.getOrCreateCatalog(
      'Hmm.System.Subsystem',
      '{}',
    );
    anchorId = (await notes.createNote(
      HmmNoteCreate(subject: 'Health', catalogId: anchorCatalog.id),
    )).id;
  });

  tearDown(() async => db.close());

  test('listCases orders newest date first, no date last', () async {
    await repo.createCase(
      HealthCase(title: 'Knee physio', date: DateTime(2025, 11, 2)),
      anchorId: anchorId,
    );
    await repo.createCase(
      const HealthCase(title: 'Undated'),
      anchorId: anchorId,
    );
    await repo.createCase(
      HealthCase(title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
      anchorId: anchorId,
    );
    final cases = await repo.listCases();
    expect(cases.map((c) => c.title), [
      'Annual exam 2026',
      'Knee physio',
      'Undated',
    ]);
    expect(cases.first.date, DateTime(2026, 3, 14));
  });

  test('createCase attaches to the anchor in the case catalog', () async {
    final c = await repo.createCase(
      HealthCase(title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
      anchorId: anchorId,
    );
    final note = (await notes.getNoteById(c.id!))!;
    expect(note.parentNoteId, anchorId);
    expect(note.subject, 'Annual exam 2026');
    final catalog = await catalogs.getCatalogByName(healthCaseCatalogName);
    expect(healthCaseCatalogName, 'Hmm.HealthMan.Case');
    expect(note.catalogId, catalog!.id);
  });

  test('updateCase renames, re-dates and keeps unknown keys', () async {
    final catalog = await catalogs.getOrCreateCatalog(
      healthCaseCatalogName,
      '{}',
    );
    final seeded = await notes.createNote(
      HmmNoteCreate(
        subject: 'Old',
        catalogId: catalog.id,
        parentNoteId: anchorId,
        content:
            '{"note":{"content":{"HealthCase":{"date":"2026-03-14","doctor":"Dr Li"}}}}',
      ),
    );
    final c = (await repo.getCase(seeded.id))!;
    await repo.updateCase(c.copyWith(title: 'New', date: DateTime(2026, 4, 1)));
    final note = (await notes.getNoteById(seeded.id))!;
    expect(note.subject, 'New');
    expect(note.content, contains('Dr Li'));
    expect(note.content, contains('2026-04-01'));
    expect(note.parentNoteId, anchorId);
  });

  test(
    'deleteCase moves every child to the anchor, then deletes the case',
    () async {
      final c = await repo.createCase(
        HealthCase(title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
        anchorId: anchorId,
      );
      final general = await catalogs.getOrCreateCatalog('General', '{}');
      final other = await catalogs.getOrCreateCatalog('Hmm.Other.Thing', '{}');
      final children = [
        for (final (s, cat) in [('a', general), ('b', general), ('c', other)])
          await notes.createNote(
            HmmNoteCreate(subject: s, catalogId: cat.id, parentNoteId: c.id),
          ),
      ];

      await repo.deleteCase(c.id!, moveNotesTo: anchorId);

      for (final child in children) {
        expect((await notes.getNoteById(child.id))!.parentNoteId, anchorId);
      }
      expect(await repo.getCase(c.id!), isNull);
      expect(await repo.listCases(), isEmpty);
    },
  );

  test('deleteCase also moves notes in Recently Deleted, so a later restore '
      'lands under Health', () async {
    final c = await repo.createCase(
      HealthCase(title: 'Knee pain', date: DateTime(2026, 10, 3)),
      anchorId: anchorId,
    );
    final general = await catalogs.getOrCreateCatalog('General', '{}');
    final trashed = await notes.createNote(
      HmmNoteCreate(
        subject: 'x-ray',
        catalogId: general.id,
        parentNoteId: c.id,
      ),
    );
    await notes.deleteNote(trashed.id);

    await repo.deleteCase(c.id!, moveNotesTo: anchorId);

    await notes.restoreNote(trashed.id);
    expect((await notes.getNoteById(trashed.id))!.parentNoteId, anchorId);
  });

  test('getCase is null for a note that is not a case', () async {
    expect(await repo.getCase(anchorId), isNull);
    expect(await repo.getCase(99999), isNull);
  });
}
