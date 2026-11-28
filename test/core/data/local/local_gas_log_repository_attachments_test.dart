import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_automobile_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_log_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_station_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_log.dart';

const _pdf = VaultRef(
  path: 'attachments/note-2/receipt.pdf',
  contentType: 'application/pdf',
  byteSize: 2000,
  originalName: 'receipt.pdf',
);

const _videoRaw = {
  'kind': 'vault',
  'path': 'attachments/note-2/clip.mov',
  'contentType': 'video/quicktime',
  'byteSize': 9,
};

void main() {
  late HmmDatabase db;
  late LocalGasLogRepository repo;
  late int autoId;

  setUp(() async {
    db = HmmDatabase(NativeDatabase.memory());
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'tester'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    final noteRepo = LocalHmmNoteRepository(db, () async => author);
    final catalogRepo = LocalNoteCatalogRepository(db);
    final autoRepo = LocalAutomobileRepository(noteRepo, catalogRepo);
    repo = LocalGasLogRepository(
      noteRepo,
      catalogRepo,
      autoRepo,
      LocalGasStationRepository(noteRepo, catalogRepo),
    );
    autoId = (await autoRepo.createAutomobile(
      Automobile(
        id: 0,
        vin: '1HGBH41JXMN109186',
        maker: 'Honda',
        brand: 'Honda',
        model: 'Civic',
        year: 2020,
        plate: 'GL-1',
        engineType: 'Gasoline',
        fuelType: 'Regular',
        meterReading: 1,
        isActive: true,
      ),
    )).id;
  });

  tearDown(() async => db.close());

  GasLog log({NoteAttachments? attachments, String? receiptNumber}) => GasLog(
    date: DateTime(2026, 5, 16),
    automobileId: autoId,
    odometer: 100,
    distance: 50,
    fuel: 5,
    fuelGrade: 'Regular',
    totalPrice: 20,
    unitPrice: 4,
    receiptNumber: receiptNumber,
    attachments: attachments ?? NoteAttachments.empty,
  );

  test('create with attachments → read back projects them', () async {
    final created = await repo.createHistoryGasLog(
      autoId,
      log(attachments: NoteAttachments.empty.copyWith(files: [_pdf])),
    );
    expect((created.attachments.files.single as VaultRef).path, _pdf.path);
    final read = await repo.getGasLogById(autoId, created.id!);
    expect((read.attachments.files.single as VaultRef).path, _pdf.path);
    final row = await (db.select(
      db.notes,
    )..where((n) => n.id.equals(created.id!))).getSingle();
    expect(row.content, isNot(contains('receipt.pdf')));
  });

  test('create without attachments leaves the column null', () async {
    final created = await repo.createHistoryGasLog(autoId, log());
    expect(created.attachments.isEmpty, isTrue);
    final row = await (db.select(
      db.notes,
    )..where((n) => n.id.equals(created.id!))).getSingle();
    expect(row.attachments, isNull);
  });

  test('update keeps receiptNumber and the attachments the caller '
      'round-trips', () async {
    final created = await repo.createHistoryGasLog(
      autoId,
      log(
        receiptNumber: 'R-77',
        attachments: NoteAttachments.empty.copyWith(files: [_pdf]),
      ),
    );
    final loaded = await repo.getGasLogById(autoId, created.id!);
    await repo.updateGasLog(
      autoId,
      created.id!,
      loaded.copyWith(comment: 'edited'),
    );
    final after = await repo.getGasLogById(autoId, created.id!);
    expect(after.receiptNumber, 'R-77');
    expect(after.comment, 'edited');
    expect((after.attachments.files.single as VaultRef).path, _pdf.path);
  });

  test('unknown attachment entries survive an edit (copyWith base)', () async {
    final created = await repo.createHistoryGasLog(autoId, log());
    await (db.update(db.notes)..where((t) => t.id.equals(created.id!))).write(
      NotesCompanion(
        attachments: Value(
          jsonEncode({
            'files': [_videoRaw],
            'linkPreviews': [
              {'url': 'u'},
            ],
          }),
        ),
      ),
    );
    final loaded = await repo.getGasLogById(autoId, created.id!);
    await repo.updateGasLog(
      autoId,
      created.id!,
      loaded.copyWith(
        attachments: loaded.attachments.copyWith(
          clearPrimaryImage: true,
          images: const [],
          files: [...loaded.attachments.files],
        ),
        comment: 'x',
      ),
    );
    final raw = (await (db.select(
      db.notes,
    )..where((t) => t.id.equals(created.id!))).getSingle()).attachments!;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    expect(jsonEncode(json['files']), contains('clip.mov'));
    expect(json['linkPreviews'], isNotNull);
  });
}
