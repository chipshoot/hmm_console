import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';

/// Empty this round; fields arrive with readers.
final class LicenceDraft implements DocDraft {
  const LicenceDraft();

  @override
  DraftSource get draftSource => DraftSource.machineReadable;

  @override
  String? get rawText => null;

  @override
  bool get isEmpty => true;
}

final class DriverLicenceType implements DocumentType<LicenceDraft> {
  const DriverLicenceType();

  @override
  String get id => 'driverLicence';

  @override
  PagePlan get pagePlan =>
      const PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front', 'back']);

  @override
  bool get sensitiveImages => true;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.never;

  @override
  List<DocReader<LicenceDraft>> readers(ReadContext ctx) => const [];

  @override
  CheckResult check(LicenceDraft draft) => const CheckResult.passed();

  @override
  LicenceDraft merge(LicenceDraft primary, LicenceDraft fallback) => primary;
}
