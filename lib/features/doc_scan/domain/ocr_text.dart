import 'scan_input.dart';

/// Recognised text of one scanned image.
final class OcrText {
  const OcrText(this.lines);

  factory OcrText.fromRaw(String text) => OcrText(text.split('\n'));

  /// Rebuilds printed rows from where each line sits on the page.
  ///
  /// Recognisers return text block by block, so a receipt printing labels
  /// in one column and values in another ("Litres:" ... "38.985") comes back
  /// as all the labels, then all the values. Lines whose vertical centres
  /// lie within half a line height of a row join it, left to right.
  factory OcrText.fromPositionedLines(List<OcrLine> lines) {
    final sorted = [
      for (final l in lines)
        if (l.text.trim().isNotEmpty) l,
    ]..sort((a, b) => a.centerY.compareTo(b.centerY));
    final rows = <List<OcrLine>>[];
    for (final line in sorted) {
      final row = rows.isEmpty ? null : rows.last;
      if (row != null) {
        final center = row.fold(0.0, (s, l) => s + l.centerY) / row.length;
        final height = row.fold(0.0, (s, l) => s + l.height) / row.length;
        final limit = 0.5 * (line.height < height ? line.height : height);
        if ((line.centerY - center).abs() < limit) {
          row.add(line);
          continue;
        }
      }
      rows.add([line]);
    }
    return OcrText([
      for (final row in rows)
        ([...row]..sort((a, b) => a.left.compareTo(b.left)))
            .map((l) => l.text.trim())
            .join(' '),
    ]);
  }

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

/// One recognised line and its box on the page (y grows downwards).
final class OcrLine {
  const OcrLine(
    this.text, {
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => bottom - top;
}

abstract interface class TextRecognizer {
  /// Images only. Returns null for a PDF or when no text was found.
  Future<OcrText?> recognize(ScanInput input);
}
