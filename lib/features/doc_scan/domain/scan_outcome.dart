import 'document_type.dart';
import 'doc_ai_policy.dart';
import 'ocr_text.dart';
import 'profiles/scan_profile.dart';

/// Result of one scan. [ocr] is the memoised recognition (null when none ran
/// or nothing was found), so save-time learning needs no second pass.
sealed class ScanOutcome<D extends DocDraft> {
  const ScanOutcome({this.ocr});
  final OcrText? ocr;
}

/// A draft that passed its type's check.
final class ScanChecked<D extends DocDraft> extends ScanOutcome<D> {
  const ScanChecked({
    required this.draft,
    required this.via,
    this.profile,
    super.ocr,
  });
  final D draft;
  final ReaderKind via;

  final ScanProfile? profile;
}

/// Readers found something, but no draft passed the check.
final class ScanUnchecked<D extends DocDraft> extends ScanOutcome<D> {
  const ScanUnchecked({
    required this.bestPartial,
    required this.problems,
    this.profile,
    super.ocr,
  });
  final D bestPartial;
  final List<String> problems;
  final ScanProfile? profile;
}

/// No reader found anything.
final class ScanEmpty<D extends DocDraft> extends ScanOutcome<D> {
  const ScanEmpty({super.ocr});
}
