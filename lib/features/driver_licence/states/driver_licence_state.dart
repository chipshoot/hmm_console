import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/data/repository_providers.dart';
import '../../id_card/id_card_photo_store.dart';
import '../domain/driver_licence.dart';

/// Reads and writes the single licence, and owns the vault work.
///
/// The repository is pure persistence, so picking bytes, writing them to the
/// vault and deleting removed ones happens here — the same split insurance and
/// service records use.
class DriverLicenceState extends AsyncNotifier<DriverLicence?> {
  /// Guards against a double-tapped save. A second tap while the first is in
  /// flight has created duplicate records in this codebase before, and here it
  /// would also persist the same image bytes twice, orphaning the first copy.
  bool _saving = false;

  @override
  Future<DriverLicence?> build() =>
      ref.watch(driverLicenceRepositoryModeProvider).getLicence();

  Future<void> save(
    DriverLicence licence, {
    PickedImageBytes? newFront,
    PickedImageBytes? newBack,
    List<VaultRef> removed = const [],
  }) async {
    if (_saving) return;
    _saving = true;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(driverLicenceRepositoryModeProvider);

      // Vault paths are keyed by note id, so on a first save with images the
      // note has to exist before the bytes can be written. Details first, then
      // images, then one more write to record their paths.
      var id = await repo.noteId();
      if (id == null && (newFront != null || newBack != null)) {
        await repo.saveLicence(licence);
        id = await repo.noteId();
      }

      var next = licence;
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

      await repo.saveLicence(next);

      // Only AFTER the write lands. Deleting first means a failed save leaves
      // the bytes gone while the note still lists their paths — an image the
      // licence claims to have that cannot be opened.
      await deleteIdCardPhotos(ref, removed);

      return next;
    });
    _saving = false;
  }
}

final driverLicenceStateProvider =
    AsyncNotifierProvider<DriverLicenceState, DriverLicence?>(
      () => DriverLicenceState(),
    );
