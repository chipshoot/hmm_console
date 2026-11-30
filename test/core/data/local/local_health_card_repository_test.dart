import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_health_card_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';

void main() {
  late HmmDatabase db;
  late LocalHmmNoteRepository notes;
  late LocalNoteCatalogRepository catalogs;
  late LocalHealthCardRepository repo;

  setUp(() async {
    db = HmmDatabase(NativeDatabase.memory());
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'health-card'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    notes = LocalHmmNoteRepository(db, () async => author);
    catalogs = LocalNoteCatalogRepository(db);
    repo = LocalHealthCardRepository(notes, catalogs);
  });

  tearDown(() async => db.close());

  test('no card at first', () async {
    expect(await repo.getCard(), isNull);
    expect(await repo.noteId(), isNull);
  });

  test('saving twice keeps one note, and reads back', () async {
    await repo.saveCard(const HealthCard(number: '1234567890'));
    await repo.saveCard(
      const HealthCard(number: '1234567890', versionCode: 'AB'),
    );
    final catalog = await catalogs.getOrCreateCatalog(
      healthCardCatalogName,
      '{}',
    );
    final all = await notes.getNotes(catalogId: catalog.id, pageSize: 50);
    expect(all.items, hasLength(1));
    expect((await repo.getCard())!.versionCode, 'AB');
  });

  test("noteUuid is the card note's uuid", () async {
    await repo.saveCard(const HealthCard(number: '1'));
    final id = (await repo.noteId())!;
    expect(await repo.noteUuid(), (await notes.getNoteById(id))!.uuid);
  });

  test('photos are stored as the note attachments', () async {
    await repo.saveCard(const HealthCard(number: '1'));
    const front = VaultRef(
      path: 'notes/1/sensitive/front.jpg',
      contentType: 'image/jpeg',
      byteSize: 3,
      sensitive: true,
    );
    await repo.saveCard(const HealthCard(number: '1', frontImage: front));
    final note = (await notes.getNoteById((await repo.noteId())!))!;
    expect(note.effectiveAttachments.images.single, front);
    expect((await repo.getCard())!.frontImage, front);
  });
}
