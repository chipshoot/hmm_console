import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../core/data/attachments/picker/image_byte_source.dart';
import '../../core/data/attachments/scanner/document_scanner.dart';

/// One side of an ID card: the document scanner's first page where there is
/// a scanner, otherwise the camera. Null when the user cancels.
Future<PickedImageBytes?> captureIdCardSide(WidgetRef ref) async {
  final scanner = ref.read(documentScannerProvider);
  if (await scanner.isAvailable()) {
    final pages = await scanner.scan();
    return pages.isEmpty ? null : pages.first;
  }
  return ref.read(imageByteSourceProvider).pick(AttachmentPickSource.camera);
}
