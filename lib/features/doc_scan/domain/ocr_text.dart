import 'scan_input.dart';

/// Recognised text of one scanned image.
final class OcrText {
  const OcrText(this.lines);

  factory OcrText.fromRaw(String text) => OcrText(text.split('\n'));

  /// Top-to-bottom reading order.
  final List<String> lines;

  /// Upper case, inner whitespace collapsed, blank lines dropped, joined by
  /// `\n`.
  String get normalized => [
    for (final l in lines)
      if (l.trim().isNotEmpty)
        l.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase(),
  ].join('\n');
}

abstract interface class TextRecognizer {
  /// Images only. Returns null for a PDF or when no text was found.
  Future<OcrText?> recognize(ScanInput input);
}
