import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_automobile_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_log_repository.dart';
import 'package:hmm_console/core/data/local/local_gas_station_repository.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hmm_console/core/network/pagination.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/gas_log/data/repositories/gas_station_repository.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_log.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_station.dart';
import 'package:hmm_console/features/gas_log/providers/selected_automobile_provider.dart';
import 'package:hmm_console/features/gas_log/states/update_gas_log_state.dart';
import 'package:hmm_console/features/gas_log/usecases/get_gas_logs_usecase.dart';
import 'package:hmm_console/features/gas_log/usecases/update_gas_log_usecase.dart';

import '../helpers/gas_log_fixtures.dart';

class _FakeUpdateGasLogUseCase implements UpdateGasLogUseCase {
  int? lastAutoId;
  int? lastId;
  GasLog? lastInput;

  @override
  Future<GasLog> call(int autoId, int id, GasLog gasLog) async {
    lastAutoId = autoId;
    lastId = id;
    lastInput = gasLog;
    return gasLog;
  }
}

class _FakeGetGasLogsUseCase implements GetGasLogsUseCase {
  @override
  Future<PaginatedResponse<GasLog>> call(
    int autoId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    return PaginatedResponse(
      items: [],
      meta: PaginationMeta(
        totalCount: 0,
        pageSize: pageSize,
        currentPage: page,
        totalPages: 1,
      ),
    );
  }
}

class _FakeGasStationRepository implements IGasStationRepository {
  @override
  Future<List<GasStation>> getGasStations() async => [];

  @override
  Future<GasStation> createGasStation(GasStation station) async =>
      station.copyWith(id: 10);

  @override
  Future<GasStation> updateGasStation(int id, GasStation station) async =>
      station;

  @override
  Future<void> deleteGasStation(int id) async {}
}

class _LocalMode extends DataModeNotifier {
  @override
  DataMode build() => DataMode.local;
}

void main() {
  test('edit with a GasLog lacking attachments leaves stored attachments '
      'unchanged', () async {
    final db = HmmDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'tester'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    final noteRepo = LocalHmmNoteRepository(db, () async => author);
    final catalogRepo = LocalNoteCatalogRepository(db);
    final autoRepo = LocalAutomobileRepository(noteRepo, catalogRepo);
    final stationRepo = LocalGasStationRepository(noteRepo, catalogRepo);
    final repo = LocalGasLogRepository(
      noteRepo,
      catalogRepo,
      autoRepo,
      stationRepo,
    );
    final autoId = (await autoRepo.createAutomobile(
      Automobile(
        id: 0,
        vin: '1HGBH41JXMN109186',
        maker: 'Honda',
        brand: 'Honda',
        model: 'Civic',
        year: 2020,
        plate: 'GL-3',
        engineType: 'Gasoline',
        fuelType: 'Regular',
        meterReading: 1,
        isActive: true,
      ),
    )).id;
    final log = GasLog(
      date: DateTime(2026, 5, 16),
      automobileId: autoId,
      odometer: 100,
      distance: 50,
      fuel: 5,
      fuelGrade: 'Regular',
      totalPrice: 20,
      unitPrice: 4,
    );
    final created = await repo.createHistoryGasLog(autoId, log);
    final stored = jsonEncode({
      'files': [
        {
          'kind': 'vault',
          'path': 'attachments/note-1/r.pdf',
          'contentType': 'application/pdf',
          'byteSize': 2,
        },
      ],
      'linkPreviews': [
        {'url': 'u'},
      ],
    });
    await (db.update(db.notes)..where((t) => t.id.equals(created.id!))).write(
      NotesCompanion(attachments: Value(stored)),
    );

    final c = ProviderContainer(
      overrides: [
        gasLogRepositoryModeProvider.overrideWithValue(repo),
        gasStationRepositoryModeProvider.overrideWithValue(stationRepo),
        dataModeProvider.overrideWith(_LocalMode.new),
        getGasLogsUseCaseProvider.overrideWithValue(_FakeGetGasLogsUseCase()),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(updateGasLogStateProvider.notifier)
        .updateGasLog(autoId, created.id!, log.copyWith(comment: 'edited'));
    expect(c.read(updateGasLogStateProvider).hasError, isFalse);

    final row = await (db.select(
      db.notes,
    )..where((t) => t.id.equals(created.id!))).getSingle();
    final json = jsonDecode(row.attachments!) as Map<String, dynamic>;
    expect(jsonEncode(json['files']), contains('r.pdf'));
    expect(json['linkPreviews'], isNotNull);
  });

  group('UpdateGasLogState', () {
    late _FakeUpdateGasLogUseCase fakeUpdateUseCase;
    late ProviderContainer container;

    setUp(() {
      fakeUpdateUseCase = _FakeUpdateGasLogUseCase();
      container = ProviderContainer(
        overrides: [
          updateGasLogUseCaseProvider.overrideWithValue(fakeUpdateUseCase),
          getGasLogsUseCaseProvider.overrideWithValue(_FakeGetGasLogsUseCase()),
          gasStationRepositoryModeProvider.overrideWithValue(
            _FakeGasStationRepository(),
          ),
        ],
      );
      // Set selected automobile so gasLogsState.refresh() works
      container.read(selectedAutomobileIdProvider.notifier).select(42);
      addTearDown(container.dispose);
    });

    test('initial state is null', () {
      final state = container.read(updateGasLogStateProvider);
      expect(state.value, isNull);
    });

    test('updateGasLog delegates to use case', () async {
      final input = GasLogFixtures.gasLog();
      await container
          .read(updateGasLogStateProvider.notifier)
          .updateGasLog(42, 1, input);

      final state = container.read(updateGasLogStateProvider);
      expect(state.value, isNotNull);
      expect(fakeUpdateUseCase.lastAutoId, 42);
      expect(fakeUpdateUseCase.lastId, 1);
    });

    test('updateGasLog sets loading then data state', () async {
      final states = <AsyncValue<GasLog?>>[];
      container.listen(updateGasLogStateProvider, (prev, next) {
        states.add(next);
      });

      await container
          .read(updateGasLogStateProvider.notifier)
          .updateGasLog(42, 1, GasLogFixtures.gasLog());

      expect(states.any((s) => s.isLoading), isTrue);
      expect(states.last.hasValue, isTrue);
    });
  });
}
