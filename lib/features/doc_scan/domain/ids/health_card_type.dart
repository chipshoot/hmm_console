import '../../data/ids/health_card_parser.dart';
import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';

/// What the phone read from a health card. Dates are calendar dates.
final class HealthCardDraft implements DocDraft {
  const HealthCardDraft({
    this.number,
    this.versionCode,
    this.issuedDate,
    this.expiryDate,
    this.province,
    this.rawText,
  });

  /// Digits only.
  final String? number;
  final String? versionCode;
  final DateTime? issuedDate;
  final DateTime? expiryDate;
  final String? province;

  @override
  final String? rawText;

  @override
  DraftSource get draftSource => DraftSource.onDeviceParser;

  @override
  bool get isEmpty =>
      number == null &&
      versionCode == null &&
      issuedDate == null &&
      expiryDate == null &&
      province == null;
}

/// A health card: front and back, an ID card. Read on the phone only, never
/// by AI, and its images are sensitive.
final class HealthCardType implements DocumentType<HealthCardDraft> {
  const HealthCardType();

  @override
  String get id => 'healthCard';

  @override
  PagePlan get pagePlan =>
      const PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front', 'back']);

  @override
  bool get sensitiveImages => true;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.never;

  @override
  List<DocReader<HealthCardDraft>> readers(ReadContext ctx) => const [
    HealthCardParserReader(),
  ];

  @override
  CheckResult check(HealthCardDraft d) =>
      d.number != null || d.expiryDate != null
      ? const CheckResult.passed()
      : const CheckResult.failed(['noNumberOrExpiry']);

  @override
  HealthCardDraft merge(HealthCardDraft primary, HealthCardDraft fallback) =>
      HealthCardDraft(
        number: primary.number ?? fallback.number,
        versionCode: primary.versionCode ?? fallback.versionCode,
        issuedDate: primary.issuedDate ?? fallback.issuedDate,
        expiryDate: primary.expiryDate ?? fallback.expiryDate,
        province: primary.province ?? fallback.province,
        rawText: primary.rawText ?? fallback.rawText,
      );
}
