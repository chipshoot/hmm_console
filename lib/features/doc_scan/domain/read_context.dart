import 'ocr_text.dart';
import 'receipts/service/receipt_draft.dart';

/// Per-scan context, built once by the pipeline.
///
/// [profiles] and [usage] are loosely typed until Task 6 introduces
/// `ScanProfile` / `ProfileUsage`.
final class ReadContext {
  /// Recognition runs at most once: the future itself is cached, so a null
  /// result and concurrent callers share the same single run.
  ReadContext.memoised({
    required this.mode,
    required Future<OcrText?> Function() ocr,
    this.profiles = const [],
    this.usage = const {},
  }) : _ocr = ocr;

  final ReceiptExtractorMode mode;
  final List<Object> profiles;
  final Map<String, Object> usage;
  final Future<OcrText?> Function() _ocr;
  Future<OcrText?>? _future;
  OcrText? _value;

  Future<OcrText?> ocr() => _future ??= _ocr().then((v) => _value = v);

  /// The recognised text once recognition has completed; null before that,
  /// and when nothing was recognised.
  OcrText? get cachedOcr => _value;

  bool get aiAllowedByMode => mode != ReceiptExtractorMode.onDevice;
}
