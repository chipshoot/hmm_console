import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_mode.dart';
import '../../../core/data/repository_providers.dart';
import '../domain/entities/gas_log.dart';
import '../states/gas_logs_state.dart';
import '../states/gas_stations_state.dart';
import '../usecases/update_gas_log_usecase.dart';

class UpdateGasLogState extends AsyncNotifier<GasLog?> {
  @override
  GasLog? build() => null;

  Future<void> updateGasLog(int autoId, int id, GasLog gasLog) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      var logToUpdate = gasLog;

      // If station name is provided but no station ID, resolve or create station
      if (gasLog.stationName != null &&
          gasLog.stationName!.isNotEmpty &&
          gasLog.stationId == null) {
        final station = await ref
            .read(gasStationsStateProvider.notifier)
            .getOrCreateStation(gasLog.stationName!);
        logToUpdate = gasLog.copyWith(stationId: station.id);
      }

      // This state has no attachment UI, so it must never change them: carry
      // the stored attachments forward (the repository writes the full set).
      if (gasLog.attachments.isEmpty) {
        try {
          if (ref.read(dataModeProvider) != DataMode.cloudApi) {
            final stored = await ref
                .read(gasLogRepositoryModeProvider)
                .getGasLogById(autoId, id);
            logToUpdate = logToUpdate.copyWith(attachments: stored.attachments);
          }
        } catch (_) {
          // Stored log unreadable (e.g. no local store wired up): keep the
          // caller's log; the update below surfaces any real failure.
        }
      }

      final updated = await ref
          .read(updateGasLogUseCaseProvider)
          .call(autoId, id, logToUpdate);
      ref.read(gasLogsStateProvider.notifier).refresh();
      return updated;
    });
  }
}

final updateGasLogStateProvider =
    AsyncNotifierProvider<UpdateGasLogState, GasLog?>(
      () => UpdateGasLogState(),
    );
