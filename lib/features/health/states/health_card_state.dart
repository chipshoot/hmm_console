import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_providers.dart';
import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/data/data_mode.dart';
import '../../../core/data/repository_providers.dart';
import '../domain/health_card.dart';

/// The health card, plus saving it with new photos. Same two-phase save as
/// the driver's licence: vault paths are keyed by the note id, so on a
/// first save with photos the note is written first.
class HealthCardState extends AsyncNotifier<HealthCard?> {
  bool _saving = false;

  @override
  Future<HealthCard?> build() =>
      ref.watch(healthCardRepositoryModeProvider).getCard();

  /// Saves [card]. [newFront]/[newBack] replace the photos; [removed] refs
  /// are deleted from the vault only after the write lands (deleting first
  /// would leave the card listing photos that can't be opened).
  Future<void> save(
    HealthCard card, {
    PickedImageBytes? newFront,
    PickedImageBytes? newBack,
    List<VaultRef> removed = const [],
  }) async {
    if (_saving) return;
    _saving = true;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(healthCardRepositoryModeProvider);
      var id = await repo.noteId();
      if (id == null && (newFront != null || newBack != null)) {
        await repo.saveCard(card);
        id = await repo.noteId();
      }
      var next = card;
      if (id != null && newFront != null) {
        next = next.copyWith(frontImage: await _persist(id, newFront));
      }
      if (id != null && newBack != null) {
        next = next.copyWith(backImage: await _persist(id, newBack));
      }
      await repo.saveCard(next);
      await _deleteRemoved(removed);
      return next;
    });
    _saving = false;
  }

  Future<VaultRef> _persist(int noteId, PickedImageBytes pick) async {
    final picker = await ref.read(imageAttachmentPickerProvider.future);
    return picker.persistToVault(
      noteId: noteId,
      bytes: pick.bytes,
      originalName: pick.originalName,
      contentTypeHint: pick.contentType,
      sensitive: true,
    );
  }

  Future<void> _deleteRemoved(List<VaultRef> removed) async {
    if (removed.isEmpty) return;
    if (ref.read(dataModeProvider) == DataMode.cloudApi) return;
    final store = await ref.read(vaultStoreProvider.future);
    for (final r in removed) {
      await store.delete(r.path);
    }
  }
}

final healthCardStateProvider =
    AsyncNotifierProvider<HealthCardState, HealthCard?>(HealthCardState.new);

/// `•••••••890`: all but the last three digits hidden.
String maskHealthNumber(String number) => number.length <= 3
    ? number
    : '${'•' * (number.length - 3)}${number.substring(number.length - 3)}';
