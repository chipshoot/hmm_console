import 'dart:typed_data';

/// Bytes of one scanned page or file (formerly `ReceiptInput`).
final class ScanInput {
  const ScanInput({
    required this.bytes,
    required this.contentType,
    this.sensitive = false,
  });

  final Uint8List bytes;

  /// `image/jpeg|png|heic|webp` or `application/pdf`.
  final String contentType;

  final bool sensitive;

  bool get isPdf => contentType == 'application/pdf';
}

/// Old name, kept so extractor signatures and existing tests compile.
typedef ReceiptInput = ScanInput;
