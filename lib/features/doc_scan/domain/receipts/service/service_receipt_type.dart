import '../../../data/extractor_reader.dart';
import '../../doc_ai_policy.dart';
import '../../document_type.dart';
import '../../page_plan.dart';
import '../../read_context.dart';
import 'receipt_draft.dart';
import 'receipt_extractor.dart';

/// A service-shop receipt: one extractor, chosen by the user's mode.
final class ServiceReceiptType implements DocumentType<ReceiptDraft> {
  const ServiceReceiptType(this.extractor, this.mode);

  final ReceiptExtractor extractor;
  final ReceiptExtractorMode mode;

  @override
  String get id => 'serviceReceipt';

  @override
  PagePlan get pagePlan => const PagePlan(minPages: 1);

  @override
  bool get sensitiveImages => false;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.allowed;

  @override
  List<DocReader<ReceiptDraft>> readers(ReadContext ctx) => [
    ExtractorReader(
      extractor,
      mode == ReceiptExtractorMode.onDevice
          ? ReaderKind.onDevice
          : ReaderKind.ai,
    ),
  ];

  @override
  CheckResult check(ReceiptDraft draft) => const CheckResult.passed();

  @override
  ReceiptDraft merge(ReceiptDraft primary, ReceiptDraft fallback) => primary;
}
