import 'doc_ai_policy.dart';
import 'document_type.dart';
import 'ocr_text.dart';
import 'profiles/scan_profile.dart';
import 'read_context.dart';
import 'receipts/service/receipt_draft.dart';
import 'scan_input.dart';
import 'scan_outcome.dart';

abstract interface class ScanPipeline {
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  );
}

/// Runs a type's readers in order; the first draft passing the check wins.
/// Exceptions from readers propagate unchanged.
final class DefaultScanPipeline implements ScanPipeline {
  DefaultScanPipeline({
    required this.recognizer,
    required this.mode,
    this.profiles,
    this.usage,
  });

  final TextRecognizer recognizer;
  final ReceiptExtractorMode Function() mode;
  final Future<List<ScanProfile>> Function(String docType)? profiles;
  final Future<Map<String, ProfileUsage>> Function()? usage;

  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async {
    final never = type.aiPolicy == DocAiPolicy.never;
    final effective = never && !input.sensitive
        ? ScanInput(
            bytes: input.bytes,
            contentType: input.contentType,
            sensitive: true,
          )
        : input;
    final ctx = ReadContext.memoised(
      mode: mode(),
      ocr: () => recognizer.recognize(effective),
      profiles: await profiles?.call(type.id) ?? const [],
      usage: await usage?.call() ?? const {},
    );
    // Read after the readers ran: matching needs the recognised text.
    ScanProfile? profileNow() =>
        type is ProfiledDocumentType<D> ? type.matchedProfile(ctx) : null;
    D? best;
    var problems = const <String>[];
    for (final r in type.readers(ctx)) {
      if (r.kind == ReaderKind.ai && (never || !ctx.aiAllowedByMode)) continue;
      final d = await r.read(effective, ctx);
      if (d == null || d.isEmpty) continue;
      final c = type.check(d);
      if (c.passed) {
        return ScanChecked<D>(
          draft: best == null ? d : type.merge(d, best),
          via: r.kind,
          profile: profileNow(),
          ocr: ctx.cachedOcr,
        );
      }
      best = best == null ? d : type.merge(best, d);
      problems = c.problems;
    }
    return best == null
        ? ScanEmpty<D>(ocr: ctx.cachedOcr)
        : ScanUnchecked<D>(
            bestPartial: best,
            problems: problems,
            profile: profileNow(),
            ocr: ctx.cachedOcr,
          );
  }
}
