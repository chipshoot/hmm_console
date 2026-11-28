import 'dart:typed_data';

import '../../../data/fuel/general_fuel_parser_reader.dart';
import '../../../data/fuel/llm_fuel_reader.dart';
import '../../../data/fuel/profile_fuel_reader.dart';
import '../../../../../core/llm/llm_client.dart';
import '../../doc_ai_policy.dart';
import '../../document_type.dart';
import '../../page_plan.dart';
import '../../profiles/profile_matcher.dart';
import '../../profiles/scan_profile.dart';
import '../../read_context.dart';
import '../service/receipt_draft.dart';
import 'fuel_checks.dart';
import 'fuel_receipt_draft.dart';

/// A gas-station receipt: one page, read through a store profile first, then
/// the mode's fallback.
final class FuelReceiptType implements ProfiledDocumentType<FuelReceiptDraft> {
  FuelReceiptType(
    this._client, {
    ProfileMatcher? matcher,
    Future<Uint8List> Function(Uint8List)? compress,
  }) : _matcher = matcher ?? ProfileMatcher(),
       _compress = compress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List)? _compress;
  final ProfileMatcher _matcher;

  @override
  String get id => 'fuelReceipt';

  @override
  PagePlan get pagePlan => const PagePlan(minPages: 1, maxPages: 1);

  @override
  bool get sensitiveImages => false;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.allowed;

  @override
  List<DocReader<FuelReceiptDraft>> readers(ReadContext ctx) =>
      switch (ctx.mode) {
        ReceiptExtractorMode.onDevice => [
          ProfileFuelReader(),
          GeneralFuelParserReader(),
        ],
        ReceiptExtractorMode.provider => [
          ProfileFuelReader(),
          LlmFuelReader(_client, compress: _compress),
        ],
        ReceiptExtractorMode.cloudAi => [ProfileFuelReader()],
      };

  @override
  CheckResult check(FuelReceiptDraft d) => fuelChecks(d).result;

  @override
  FuelReceiptDraft merge(FuelReceiptDraft primary, FuelReceiptDraft fallback) =>
      mergeFuel(primary, fallback);

  @override
  ScanProfile? matchedProfile(ReadContext ctx) {
    final text = ctx.cachedOcr;
    return text == null ? null : _matcher.match(text, ctx.profiles, ctx.usage);
  }
}
