import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/data/repository_providers.dart';
import '../../id_card/id_card_photo_store.dart';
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
        next = next.copyWith(
          frontImage: await persistIdCardPhoto(ref, id, newFront),
        );
      }
      if (id != null && newBack != null) {
        next = next.copyWith(
          backImage: await persistIdCardPhoto(ref, id, newBack),
        );
      }
      await repo.saveCard(next);
      await deleteIdCardPhotos(ref, removed);
      return next;
    });
    _saving = false;
  }
}

final healthCardStateProvider =
    AsyncNotifierProvider<HealthCardState, HealthCard?>(HealthCardState.new);
