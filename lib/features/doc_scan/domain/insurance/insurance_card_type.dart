import 'dart:typed_data';

import '../../../../core/llm/llm_client.dart';
import '../../data/insurance/insurance_card_parser_reader.dart';
import '../../data/insurance/llm_insurance_card_reader.dart';
import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';
import '../receipts/service/receipt_draft.dart';
import 'insurance_card_checks.dart';
import 'insurance_card_draft.dart';

/// A pink slip (proof-of-insurance card): one page. Read by the user's AI
/// provider (provider mode only), then the phone's text rules.
final class InsuranceCardType implements DocumentType<InsuranceCardDraft> {
  InsuranceCardType(
    this._client, {
    Future<Uint8List> Function(Uint8List)? compress,
  }) : _compress = compress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List)? _compress;

  @override
  String get id => 'insuranceCard';

  @override
  PagePlan get pagePlan => const PagePlan(minPages: 1, maxPages: 1);

  /// A name and maybe an address, no ID number: like receipts.
  @override
  bool get sensitiveImages => false;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.allowed;

  @override
  List<DocReader<InsuranceCardDraft>> readers(ReadContext ctx) => [
    // The Hmm server has no pink slip reader, so Hmm cloud AI reads on the
    // phone.
    if (ctx.mode == ReceiptExtractorMode.provider)
      LlmInsuranceCardReader(_client, compress: _compress),
    const InsuranceCardParserReader(),
  ];

  @override
  CheckResult check(InsuranceCardDraft draft) => insuranceCardCheck(draft);

  @override
  InsuranceCardDraft merge(
    InsuranceCardDraft primary,
    InsuranceCardDraft fallback,
  ) => mergeInsuranceCards(primary, fallback);
}
