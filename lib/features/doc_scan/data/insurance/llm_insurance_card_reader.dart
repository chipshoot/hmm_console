import 'package:flutter/foundation.dart';

import '../../../../core/llm/contract/contract.dart';
import '../../../../core/llm/llm_client.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/insurance/insurance_card_draft.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import '../llm_receipt_extractor.dart' show defaultReceiptCompress;
import 'insurance_card_llm_schema.dart';

/// Reads a pink slip through the user's own AI provider (purpose
/// `insuranceCards`). [LlmException]s propagate unchanged, so the caller can
/// ask for consent.
class LlmInsuranceCardReader implements DocReader<InsuranceCardDraft> {
  LlmInsuranceCardReader(
    this._client, {
    Future<Uint8List> Function(Uint8List)? compress,
  }) : _compress = compress ?? defaultReceiptCompress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List) _compress;

  @override
  ReaderKind get kind => ReaderKind.ai;

  @override
  Future<InsuranceCardDraft?> read(ScanInput input, ReadContext ctx) async {
    if (input.sensitive) throw const LlmSensitiveRefused();
    final part = input.isPdf
        ? DocumentPart(input.bytes) as LlmPart
        : ImagePart(await _compress(input.bytes), 'image/jpeg');
    final response = await _client.complete(
      LlmRequest(
        system: insuranceCardLlmPrompt,
        messages: [
          LlmMessage(role: LlmRole.user, parts: [part]),
        ],
        responseSchema: insuranceCardLlmSchema,
        containsSensitive: input.sensitive,
        maxTokens: 512,
      ),
      purpose: 'insuranceCards',
    );
    final json = response.json;
    if (json == null) throw const LlmBadResponse('no json');
    final draft = _fromJson(Map<String, dynamic>.from(json));
    return draft.isEmpty ? null : draft;
  }

  static String? _str(Object? v) {
    final s = v is String ? v.trim() : null;
    return s == null || s.isEmpty ? null : s;
  }

  /// `YYYY-MM-DD` as a local date; null for anything else or an impossible
  /// date (DateTime would roll 2027-13-40 over instead of failing).
  static DateTime? _date(Object? v) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(_str(v) ?? '');
    if (m == null) return null;
    final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
    if (mo < 1 || mo > 12 || d < 1 || d > DateTime(y, mo + 1, 0).day) {
      return null;
    }
    return DateTime(y, mo, d);
  }

  static InsuranceCardDraft _fromJson(Map<String, dynamic> j) =>
      InsuranceCardDraft(
        source: DraftSource.provider,
        insurer: _str(j['insurer']),
        policyNumber: _str(j['policyNumber']),
        effectiveDate: _date(j['effectiveDate']),
        expiryDate: _date(j['expiryDate']),
        vin: _str(j['vin'])?.toUpperCase(),
        vehicleYear: _str(j['vehicleYear']),
        vehicleMake: _str(j['vehicleMake']),
        vehicleModel: _str(j['vehicleModel']),
        namedInsured: _str(j['namedInsured']),
      );
}
