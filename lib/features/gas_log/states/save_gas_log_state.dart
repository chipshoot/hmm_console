import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_providers.dart';
import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/picker/file_byte_source.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/data/data_mode.dart';
import '../../../core/data/repository_providers.dart';
import '../domain/entities/gas_log.dart';
import '../usecases/create_gas_log_usecase.dart';
import '../usecases/create_history_gas_log_usecase.dart';
import 'automobiles_state.dart';
import 'gas_logs_state.dart';
import 'gas_stations_state.dart';

/// Create-or-update a gas log together with its receipt attachments.
///
/// Mirrors `MutateServiceRecordState.save`: the log is written first (to get
/// a note id), pending picks persist under that id, then the attachments
/// column is written. Vault work is skipped in cloudApi and whenever there is
/// nothing to persist or remove.
class SaveGasLogState extends AsyncNotifier<GasLog?> {
  @override
  GasLog? build() => null;

  Future<void> save({
    required int autoId,
    required GasLog gasLog,
    required int? editingId,
    required bool isHistorical,
    List<PickedImageBytes> pendingImages = const [],
    List<PickedFileBytes> pendingFiles = const [],
    List<VaultRef> retained = const [],
    List<VaultRef> removed = const [],
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(gasLogRepositoryModeProvider);
      final isEdit = editingId != null;

      // Station resolution, as CreateGasLogState / UpdateGasLogState do.
      var toSave = gasLog;
      if (gasLog.stationName != null &&
          gasLog.stationName!.isNotEmpty &&
          gasLog.stationId == null) {
        final station = await ref
            .read(gasStationsStateProvider.notifier)
            .getOrCreateStation(gasLog.stationName!);
        toSave = gasLog.copyWith(stationId: station.id);
      }

      // 1. Create the log, or on edit read the stored attachments FIRST (the
      //    base that keeps unknown entries) and skip the write: a single
      //    write in step 4 carries content and attachments together.
      final isCloudApi = ref.read(dataModeProvider) == DataMode.cloudApi;
      GasLog saved;
      NoteAttachments base = NoteAttachments.empty;
      if (isEdit) {
        if (!isCloudApi) {
          base = (await repo.getGasLogById(autoId, editingId)).attachments;
        }
        saved = toSave.copyWith(id: editingId);
      } else if (isHistorical) {
        saved = await ref
            .read(createHistoryGasLogUseCaseProvider)
            .call(autoId, toSave);
      } else {
        saved = await ref
            .read(createGasLogUseCaseProvider)
            .call(autoId, toSave);
      }
      final noteId = saved.id!;

      // 2. Persist pending picks (never touch the vault otherwise).
      final newRefs = <VaultRef>[];
      final hasPicks = pendingImages.isNotEmpty || pendingFiles.isNotEmpty;
      if (!isCloudApi && hasPicks) {
        final picker = await ref.read(imageAttachmentPickerProvider.future);
        for (final img in pendingImages) {
          newRefs.add(
            await picker.persistToVault(
              noteId: noteId,
              bytes: img.bytes,
              originalName: img.originalName,
              contentTypeHint: img.contentType,
            ),
          );
        }
        for (final f in pendingFiles) {
          newRefs.add(
            await picker.persistFileToVault(
              noteId: noteId,
              bytes: f.bytes,
              originalName: f.originalName,
              contentType: f.contentType ?? 'application/pdf',
            ),
          );
        }
      }

      // 3. Merge retained + new, rebuilding from the stored attachments on
      //    edit so unknown entries written by newer builds survive.
      bool isImage(VaultRef r) => r.contentType.startsWith('image/');
      final all = [...retained, ...newRefs];
      final attachments = base.copyWith(
        clearPrimaryImage: true,
        images: all.where(isImage).toList(),
        files: all.where((r) => !isImage(r)).toList(),
      );

      // 4. Write the column (a new log with nothing attached is already
      //    complete after step 1).
      if (isEdit || attachments.isNotEmpty || removed.isNotEmpty) {
        saved = await repo.updateGasLog(
          autoId,
          noteId,
          toSave.copyWith(id: noteId, attachments: attachments),
        );
      }

      // 5. Delete removed bytes only after the write landed.
      if (!isCloudApi && removed.isNotEmpty) {
        final store = await ref.read(vaultStoreProvider.future);
        for (final r in removed) {
          await store.delete(r.path);
        }
      }

      if (!isEdit && !isHistorical) {
        ref.read(automobilesStateProvider.notifier).refresh();
      }
      ref.read(gasLogsStateProvider.notifier).refresh();
      return saved;
    });
  }
}

final saveGasLogStateProvider = AsyncNotifierProvider<SaveGasLogState, GasLog?>(
  () => SaveGasLogState(),
);
