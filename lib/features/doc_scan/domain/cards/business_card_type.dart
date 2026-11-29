import 'dart:typed_data';

import '../../../../core/llm/llm_client.dart';
import '../../data/cards/card_parser_reader.dart';
import '../../data/cards/contact_code_scanner.dart';
import '../../data/cards/llm_card_reader.dart';
import '../../data/cards/qr_card_reader.dart';
import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';
import '../receipts/service/receipt_draft.dart';
import 'business_card_draft.dart';
import 'card_checks.dart';

/// A business card: front and an optional back. Read through its QR contact
/// code first, then the user's AI provider (provider mode only), then the
/// phone's text rules.
final class BusinessCardType implements DocumentType<BusinessCardDraft> {
  BusinessCardType(
    this._client,
    this._scanner, {
    Future<Uint8List> Function(Uint8List)? compress,
  }) : _compress = compress;

  final LlmClient _client;
  final ContactCodeScanner _scanner;
  final Future<Uint8List> Function(Uint8List)? _compress;

  @override
  String get id => 'businessCard';

  @override
  PagePlan get pagePlan =>
      const PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front', 'back']);

  @override
  bool get sensitiveImages => false;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.allowed;

  @override
  List<DocReader<BusinessCardDraft>> readers(ReadContext ctx) => [
    QrCardReader(_scanner),
    // The Hmm server has no card reader, so Hmm cloud AI reads on the phone.
    if (ctx.mode == ReceiptExtractorMode.provider)
      LlmCardReader(_client, compress: _compress),
    const CardParserReader(),
  ];

  @override
  CheckResult check(BusinessCardDraft draft) => cardCheck(draft);

  @override
  BusinessCardDraft merge(
    BusinessCardDraft primary,
    BusinessCardDraft fallback,
  ) => mergeCards(primary, fallback);
}
