import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/picker/file_byte_source.dart';
import 'package:hmm_console/core/data/attachments/picker/image_attachment_picker.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_automobile_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_log_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_station_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/data/vault/vault_store.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_log.dart';
import 'package:hmm_console/features/gas_log/states/gas_stations_state.dart';
import 'package:hmm_console/features/gas_log/states/save_gas_log_state.dart';

class _MemVault implements IVaultStore {
  final Map<String, Uint8List> store = {};
  final List<String> deleted = [];
  int touched = 0;
  @override
  Future<void> putBytes(String p, Uint8List b, {String? contentType}) async =>
      store[p] = b;
  @override
  Future<Uint8List> getBytes(String p) async => store[p]!;
  @override
  Future<bool> exists(String p) async => store.containsKey(p);
  @override
  Future<void> delete(String p) async {
    deleted.add(p);
    store.remove(p);
  }

  @override
  Future<List<VaultEntry>> list(String prefix) async => const [];
}

class _FakePicker implements IImageAttachmentPicker {
  _FakePicker(this.vault);
  final _MemVault vault;
  int _n = 0;
  @override
  Future<VaultRef?> pickForNote({
    required int noteId,
    AttachmentPickSource source = AttachmentPickSource.gallery,
  }) async => null;
  @override
  Future<VaultRef> persistToVault({
    required int noteId,
    required Uint8List bytes,
    required String originalName,
    String? contentTypeHint,
    bool sensitive = false,
  }) async {
    final path = 'attachments/note-$noteId/img${_n++}.jpg';
    await vault.putBytes(path, bytes, contentType: 'image/jpeg');
    return VaultRef(
      path: path,
      contentType: 'image/jpeg',
      byteSize: bytes.length,
      originalName: originalName,
    );
  }

  @override
  Future<VaultRef> persistFileToVault({
    required int noteId,
    required Uint8List bytes,
    required String originalName,
    required String contentType,
    bool sensitive = false,
  }) async {
    final path = 'attachments/note-$noteId/file${_n++}.pdf';
    await vault.putBytes(path, bytes, contentType: contentType);
    return VaultRef(
      path: path,
      contentType: contentType,
      byteSize: bytes.length,
      originalName: originalName,
    );
  }
}

class _StubMode extends DataModeNotifier {
  _StubMode(this._m);
  final DataMode _m;
  @override
  DataMode build() => _m;
}

void main() {
  late HmmDatabase db;
  late _MemVault vault;
  late LocalGasLogRepository gasRepo;
  late LocalGasStationRepository stationRepo;
  late LocalAutomobileRepository autoRepo;
  late int autoId;

  ProviderContainer container({
    DataMode mode = DataMode.local,
    bool failVault = false,
  }) {
    final c = ProviderContainer(
      overrides: [
        gasLogRepositoryModeProvider.overrideWithValue(gasRepo),
        gasStationRepositoryModeProvider.overrideWithValue(stationRepo),
        automobileRepositoryModeProvider.overrideWithValue(autoRepo),
        vaultStoreProvider.overrideWith(
          (ref) async => failVault ? throw StateError('vault touched') : vault,
        ),
        imageAttachmentPickerProvider.overrideWith(
          (ref) async => failVault
              ? throw StateError('picker touched')
              : _FakePicker(vault),
        ),
        dataModeProvider.overrideWith(() => _StubMode(mode)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() async {
    db = HmmDatabase(NativeDatabase.memory());
    vault = _MemVault();
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'tester'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    final noteRepo = LocalHmmNoteRepository(db, () async => author);
    final catalogRepo = LocalNoteCatalogRepository(db);
    autoRepo = LocalAutomobileRepository(noteRepo, catalogRepo);
    stationRepo = LocalGasStationRepository(noteRepo, catalogRepo);
    gasRepo = LocalGasLogRepository(
      noteRepo,
      catalogRepo,
      autoRepo,
      stationRepo,
    );
    autoId = (await autoRepo.createAutomobile(
      Automobile(
        id: 0,
        vin: '1HGBH41JXMN109186',
        maker: 'Honda',
        brand: 'Honda',
        model: 'Civic',
        year: 2020,
        plate: 'GL-2',
        engineType: 'Gasoline',
        fuelType: 'Regular',
        meterReading: 1,
        isActive: true,
      ),
    )).id;
  });

  tearDown(() async => db.close());

  GasLog newLog({String? stationName}) => GasLog(
    date: DateTime(2026, 5, 16),
    automobileId: autoId,
    odometer: 100,
    distance: 50,
    fuel: 5,
    fuelGrade: 'Regular',
    totalPrice: 20,
    unitPrice: 4,
    stationName: stationName,
  );

  PickedFileBytes pdf() => PickedFileBytes(
    bytes: Uint8List.fromList([8]),
    originalName: 'r.pdf',
    contentType: 'application/pdf',
  );

  test('new log with a pending image persists under the new note id and '
      'writes attachments', () async {
    final c = container();
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: newLog(),
          editingId: null,
          isHistorical: true,
          pendingImages: [
            PickedImageBytes(
              bytes: Uint8List.fromList([9]),
              originalName: 'p.jpg',
            ),
          ],
        );
    final saved = c.read(saveGasLogStateProvider).value!;
    final read = await gasRepo.getGasLogById(autoId, saved.id!);
    expect(read.attachments.images, hasLength(1));
    expect(
      (read.attachments.images.single as VaultRef).path,
      contains('note-${saved.id}'),
    );
    expect(saved.attachments.images, hasLength(1));
  });

  test('new log without picks never touches the vault', () async {
    final c = container(failVault: true);
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: newLog(),
          editingId: null,
          isHistorical: false,
        );
    expect(c.read(saveGasLogStateProvider).hasError, isFalse);
    expect(c.read(saveGasLogStateProvider).value, isNotNull);
    expect((await gasRepo.getGasLogs(autoId)).items, hasLength(1));
  });

  test('edit with a removed ref deletes bytes only after the write', () async {
    final c = container();
    const ref = VaultRef(
      path: 'attachments/note-x/old.pdf',
      contentType: 'application/pdf',
      byteSize: 3,
    );
    vault.store[ref.path] = Uint8List.fromList([1, 2, 3]);
    final created = await gasRepo.createHistoryGasLog(
      autoId,
      newLog().copyWith(
        attachments: NoteAttachments.empty.copyWith(files: [ref]),
      ),
    );
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: created,
          editingId: created.id,
          isHistorical: true,
          removed: const [ref],
        );
    expect(vault.deleted, [ref.path]);
    final read = await gasRepo.getGasLogById(autoId, created.id!);
    expect(read.attachments.files, isEmpty);
  });

  test('cloudApi skips vault work entirely', () async {
    final c = container(mode: DataMode.cloudApi, failVault: true);
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: newLog(),
          editingId: null,
          isHistorical: true,
          pendingFiles: [pdf()],
        );
    expect(c.read(saveGasLogStateProvider).hasError, isFalse);
    expect(vault.store, isEmpty);
  });

  test('station name without id is resolved like today', () async {
    final c = container();
    // The screen has the station list loaded before a save; do the same.
    await c.read(gasStationsStateProvider.future);
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: newLog(stationName: 'Shell'),
          editingId: null,
          isHistorical: true,
        );
    final saved = c.read(saveGasLogStateProvider).value!;
    expect(saved.stationId, isNotNull);
    final stations = await stationRepo.getGasStations();
    expect(stations.map((s) => s.name), ['Shell']);
  });

  test('edit with empty GasLog attachments keeps unknown entries and the '
      'retained image', () async {
    final c = container();
    final created = await gasRepo.createHistoryGasLog(autoId, newLog());
    const img = {
      'kind': 'vault',
      'path': 'attachments/note-9/keep.jpg',
      'contentType': 'image/jpeg',
      'byteSize': 1,
    };
    await (db.update(db.notes)..where((t) => t.id.equals(created.id!))).write(
      NotesCompanion(
        attachments: Value(
          jsonEncode({
            'images': [img],
            'files': [
              {
                'kind': 'vault',
                'path': 'attachments/note-9/clip.mov',
                'contentType': 'video/quicktime',
                'byteSize': 9,
              },
            ],
            'linkPreviews': [
              {'url': 'u'},
            ],
          }),
        ),
      ),
    );
    await c
        .read(saveGasLogStateProvider.notifier)
        .save(
          autoId: autoId,
          gasLog: newLog().copyWith(id: created.id, comment: 'edited'),
          editingId: created.id,
          isHistorical: true,
          retained: const [
            VaultRef(
              path: 'attachments/note-9/keep.jpg',
              contentType: 'image/jpeg',
              byteSize: 1,
            ),
          ],
        );
    expect(c.read(saveGasLogStateProvider).hasError, isFalse);
    final raw = (await (db.select(
      db.notes,
    )..where((t) => t.id.equals(created.id!))).getSingle()).attachments!;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    expect(jsonEncode(json['images']), contains('keep.jpg'));
    expect(jsonEncode(json['files']), contains('clip.mov'));
    expect(json['linkPreviews'], isNotNull);
  });
}
