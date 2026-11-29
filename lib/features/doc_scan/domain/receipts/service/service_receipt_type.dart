import 'dart:math' as math;

import '../../../data/extractor_reader.dart';
import '../../../data/general_service_parser_reader.dart';
import '../../doc_ai_policy.dart';
import '../../document_type.dart';
import '../../page_plan.dart';
import '../../read_context.dart';
import 'receipt_draft.dart';
import 'receipt_extractor.dart';

/// A service-shop receipt. With AI allowed, the AI [extractor] reads first;
/// the phone's parser always runs last, so an empty or inconsistent AI reply
/// still gets whatever the phone could read.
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
    if (mode != ReceiptExtractorMode.onDevice)
      ExtractorReader(extractor, ReaderKind.ai),
    const GeneralServiceParserReader(),
  ];

  /// A total is needed; priced line items plus tax must reach it.
  @override
  CheckResult check(ReceiptDraft draft) {
    final total = draft.total;
    if (total == null) return const CheckResult.failed(['missingTotal']);
    final prices = [
      for (final i in draft.lineItems)
        i.amount ?? (i.unitCost == null ? null : i.unitCost! * i.quantity),
    ];
    if (prices.isEmpty || prices.contains(null)) {
      return const CheckResult.passed();
    }
    final sum = prices.fold<double>(0, (s, p) => s + p!) + (draft.tax ?? 0);
    final tol = math.max(0.05, 0.01 * total);
    return (sum - total).abs() <= tol + 1e-9
        ? const CheckResult.passed()
        : const CheckResult.failed(['itemsDontAddUp']);
  }

  @override
  ReceiptDraft merge(ReceiptDraft primary, ReceiptDraft fallback) =>
      ReceiptDraft(
        source: primary.source,
        shopName: primary.shopName ?? fallback.shopName,
        date: primary.date ?? fallback.date,
        odometer: primary.odometer ?? fallback.odometer,
        serviceType: primary.serviceType ?? fallback.serviceType,
        lineItems: primary.lineItems.isNotEmpty
            ? primary.lineItems
            : fallback.lineItems,
        tax: primary.tax ?? fallback.tax,
        total: primary.total ?? fallback.total,
        currency: primary.currency ?? fallback.currency,
        rawText: primary.rawText ?? fallback.rawText,
      );
}
