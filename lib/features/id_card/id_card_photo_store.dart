import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/attachments/attachment_providers.dart';
import '../../core/data/attachments/attachment_ref.dart';
import '../../core/data/attachments/picker/image_byte_source.dart';
import '../../core/data/data_mode.dart';

/// Writes one side of an ID card to the vault. Always `sensitive: true`, so
/// it lands encrypted behind Face ID / PIN.
Future<VaultRef> persistIdCardPhoto(
  Ref ref,
  int noteId,
  PickedImageBytes pick,
) async {
  final picker = await ref.read(imageAttachmentPickerProvider.future);
  return picker.persistToVault(
    noteId: noteId,
    bytes: pick.bytes,
    originalName: pick.originalName,
    contentTypeHint: pick.contentType,
    sensitive: true,
  );
}

/// Deletes replaced or removed photos. Call only AFTER the card's write has
/// landed: deleting first would leave a card listing photos that can't be
/// opened. Nothing to do in Cloud API mode (no local vault).
Future<void> deleteIdCardPhotos(Ref ref, List<VaultRef> removed) async {
  if (removed.isEmpty) return;
  if (ref.read(dataModeProvider) == DataMode.cloudApi) return;
  final store = await ref.read(vaultStoreProvider.future);
  for (final r in removed) {
    await store.delete(r.path);
  }
}
