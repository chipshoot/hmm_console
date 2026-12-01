import '../../features/health/data/i_health_card_repository.dart';
import '../../features/health/data/i_health_case_repository.dart';
import 'local/local_health_card_repository.dart';
import 'local/local_health_case_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/automobile_records/data/repositories/insurance_repository.dart';
import '../../features/automobile_records/data/repositories/scheduled_service_repository.dart';
import '../../features/automobile_records/data/repositories/service_record_repository.dart';
import '../../features/gas_log/data/repositories/automobile_repository.dart';
import '../../features/gas_log/data/repositories/gas_log_api_repository.dart';
import '../../features/gas_log/data/repositories/gas_station_repository.dart';
import '../../features/gas_log/data/repositories/i_gas_log_repository.dart';
import 'data_mode.dart';
import '../../features/cheatsheet/data/i_cheatsheet_repository.dart';
import '../../features/contacts/data/i_contact_repository.dart';
import '../../features/cheatsheet/data/repositories/cheatsheet_api_repository.dart';
import 'local/local_automobile_repository.dart';
import 'local/local_author_repository.dart';
import 'local/local_cheatsheet_repository.dart';
import 'local/local_contact_repository.dart';
import 'local/local_gas_log_repository.dart';
import 'local/local_gas_station_repository.dart';
import 'local/local_insurance_repository.dart';
import 'local/local_note_catalog_repository.dart';
import 'local/local_hmm_note_repository.dart';
import 'local/local_scheduled_service_repository.dart';
import 'local/local_service_record_repository.dart';
import 'local/local_note_state_repository.dart';
import 'local/local_tag_repository.dart';
import '../../features/driver_licence/data/i_driver_licence_repository.dart';
import 'local/local_driver_licence_repository.dart';

// Local SQLite is the source of truth for both `local` and `cloudStorage`
// modes. CloudStorage layers a sync engine on top of the same local store; only
// `cloudApi` routes directly at the API repositories.
bool _useLocal(DataMode mode) =>
    mode == DataMode.local || mode == DataMode.cloudStorage;

final hmmNoteRepositoryProvider = Provider<IHmmNoteRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localHmmNoteRepositoryProvider);
  throw UnimplementedError('API note repository not yet implemented');
});

final authorRepositoryProvider = Provider<IAuthorRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localAuthorRepositoryProvider);
  throw UnimplementedError('API author repository not yet implemented');
});

final tagRepositoryProvider = Provider<ITagRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localTagRepositoryProvider);
  throw UnimplementedError('API tag repository not yet implemented');
});

final noteStateRepositoryProvider = Provider<INoteStateRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localNoteStateRepositoryProvider);
  throw UnimplementedError('API note state repository not yet implemented');
});

final noteCatalogRepositoryProvider = Provider<INoteCatalogRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localNoteCatalogRepositoryProvider);
  throw UnimplementedError('API note catalog repository not yet implemented');
});

final gasLogRepositoryModeProvider = Provider<IGasLogRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  return _useLocal(mode)
      ? ref.watch(localGasLogRepositoryProvider)
      : ref.watch(gasLogRepositoryProvider);
});

final automobileRepositoryModeProvider = Provider<IAutomobileRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  return _useLocal(mode)
      ? ref.watch(localAutomobileRepositoryProvider)
      : ref.watch(automobileRepositoryProvider);
});

final gasStationRepositoryModeProvider = Provider<IGasStationRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  return _useLocal(mode)
      ? ref.watch(localGasStationRepositoryProvider)
      : ref.watch(gasStationRepositoryProvider);
});

final insuranceRepositoryModeProvider = Provider<IInsuranceRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  return _useLocal(mode)
      ? ref.watch(localInsuranceRepositoryProvider)
      : ref.watch(insuranceRepositoryProvider);
});

final serviceRecordRepositoryModeProvider = Provider<IServiceRecordRepository>((
  ref,
) {
  final mode = ref.watch(dataModeProvider);
  return _useLocal(mode)
      ? ref.watch(localServiceRecordRepositoryProvider)
      : ref.watch(serviceRecordRepositoryProvider);
});

final scheduledServiceRepositoryModeProvider =
    Provider<IScheduledServiceRepository>((ref) {
      final mode = ref.watch(dataModeProvider);
      return _useLocal(mode)
          ? ref.watch(localScheduledServiceRepositoryProvider)
          : ref.watch(scheduledServiceRepositoryProvider);
    });

final cheatsheetRepositoryModeProvider = Provider<ICheatsheetRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localCheatsheetRepositoryProvider);
  return ref.watch(cheatsheetApiRepositoryProvider);
});

/// cloudApi has no contacts repository until the backend plan ships. Throws
/// [ContactsCloudApiUnavailable] (an [UnimplementedError]) so the UI can
/// recognise it and show a friendly message rather than an empty address book.
final contactRepositoryModeProvider = Provider<IContactRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localContactRepositoryProvider);
  throw ContactsCloudApiUnavailable();
});

/// The licence has no API repository. The UI hides the feature outside the
/// local-backed modes, so reaching the throw is a wiring bug rather than a
/// user-facing state.
/// The health card: local/cloudStorage only, like the driver's licence.
final healthCardRepositoryModeProvider = Provider<IHealthCardRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localHealthCardRepositoryProvider);
  throw const HealthCardCloudApiUnavailable();
});

/// Health cases: local/cloudStorage only, like the health card.
final healthCaseRepositoryModeProvider = Provider<IHealthCaseRepository>((ref) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localHealthCaseRepositoryProvider);
  throw const HealthCasesCloudApiUnavailable();
});

final driverLicenceRepositoryModeProvider = Provider<IDriverLicenceRepository>((
  ref,
) {
  final mode = ref.watch(dataModeProvider);
  if (_useLocal(mode)) return ref.watch(localDriverLicenceRepositoryProvider);
  throw UnimplementedError('driver licence has no cloudApi repository');
});
