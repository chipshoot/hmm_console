import 'ocr_text.dart';
import 'receipts/service/receipt_draft.dart';

/// Per-scan context, built once by the pipeline.
///
/// [profiles] and [usage] are loosely typed until Task 6 introduces
/// `ScanProfile` / `ProfileUsage`.
final class ReadContext {
  ReadContext({
    required this.mode,
    required Future<OcrText?> Function() ocr,
    OcrText? cachedOcr,
    this.profiles = const [],
    this.usage = const {},
  }) : _ocr = ocr,
       _cached = cachedOcr;

  final ReceiptExtractorMode mode;
  final List<Object> profiles;
  final Map<String, Object> usage;
  final Future<OcrText?> Function() _ocr;
  OcrText? _cached;

  /// Runs recognition via the supplied function (memoisation arrives with the
  /// pipeline in Task 3; this only remembers a non-null result).
  Future<OcrText?> ocr() async => _cached ??= await _ocr();

  /// The memoised value, without triggering recognition.
  OcrText? get cachedOcr => _cached;

  bool get aiAllowedByMode => mode != ReceiptExtractorMode.onDevice;
}
