import 'doc_ai_policy.dart';
import 'page_plan.dart';
import 'profiles/scan_profile.dart';
import 'read_context.dart';
import 'scan_input.dart';

/// Every draft a reader produces.
abstract interface class DocDraft {
  DraftSource get draftSource;
  String? get rawText;

  /// True when no field was found (a reader returns null instead of this).
  bool get isEmpty;
}

final class CheckResult {
  const CheckResult.passed() : passed = true, problems = const [];
  const CheckResult.failed(this.problems) : passed = false;

  final bool passed;

  /// Stable codes, e.g. `volumeTimesPrice`, not prose.
  final List<String> problems;
}

/// One way of reading a document.
abstract interface class DocReader<D extends DocDraft> {
  ReaderKind get kind;

  /// Returns null when it found nothing. Throws only for real failures.
  Future<D?> read(ScanInput input, ReadContext ctx);
}

/// A kind of document: its pages, readers, checks and AI policy.
abstract interface class DocumentType<D extends DocDraft> {
  /// Wire id: serviceReceipt | fuelReceipt | driverLicence.
  String get id;
  PagePlan get pagePlan;
  bool get sensitiveImages;
  DocAiPolicy get aiPolicy;

  /// Ordered readers for this context. MAY return AI readers; the pipeline
  /// removes them when [aiPolicy] is never or the mode forbids AI.
  List<DocReader<D>> readers(ReadContext ctx);
  CheckResult check(D draft);

  /// Fields missing in [primary] are taken from [fallback]; never overwrites.
  D merge(D primary, D fallback);
}

/// A type whose scans can be read through a stored [ScanProfile].
abstract interface class ProfiledDocumentType<D extends DocDraft>
    implements DocumentType<D> {
  /// The profile that matches this scan, or null.
  ScanProfile? matchedProfile(ReadContext ctx);
}
