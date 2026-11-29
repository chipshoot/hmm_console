import 'package:flutter/foundation.dart';

import '../../../../core/llm/contract/contract.dart';
import '../../../../core/llm/llm_client.dart';
import '../../domain/cards/business_card_draft.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import '../llm_receipt_extractor.dart' show defaultReceiptCompress;
import 'card_llm_schema.dart';

/// Reads a business card through the user's own AI provider (purpose
/// `cards`). [LlmException]s propagate unchanged, so the caller can ask for
/// consent.
class LlmCardReader implements DocReader<BusinessCardDraft> {
  LlmCardReader(this._client, {Future<Uint8List> Function(Uint8List)? compress})
    : _compress = compress ?? defaultReceiptCompress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List) _compress;

  @override
  ReaderKind get kind => ReaderKind.ai;

  @override
  Future<BusinessCardDraft?> read(ScanInput input, ReadContext ctx) async {
    if (input.sensitive) throw const LlmSensitiveRefused();
    final part = input.isPdf
        ? DocumentPart(input.bytes) as LlmPart
        : ImagePart(await _compress(input.bytes), 'image/jpeg');
    final response = await _client.complete(
      LlmRequest(
        system: cardLlmPrompt,
        messages: [
          LlmMessage(role: LlmRole.user, parts: [part]),
        ],
        responseSchema: cardLlmSchema,
        containsSensitive: input.sensitive,
        maxTokens: 1024,
      ),
      purpose: 'cards',
    );
    final json = response.json;
    if (json == null) throw const LlmBadResponse('no json');
    final draft = _fromJson(Map<String, dynamic>.from(json));
    return draft.isEmpty ? null : draft;
  }

  static BusinessCardDraft _fromJson(Map<String, dynamic> j) {
    String? str(Object? v) {
      final s = v is String ? v.trim() : null;
      return s == null || s.isEmpty ? null : s;
    }

    final phones = <CardPhone>[];
    final rawPhones = j['phones'];
    if (rawPhones is List) {
      for (final p in rawPhones) {
        if (p is! Map) continue;
        final n = str(p['number']);
        if (n == null) continue;
        phones.add(
          CardPhone(n, switch (p['kind']) {
            'mobile' => CardPhoneKind.mobile,
            'work' => CardPhoneKind.work,
            'fax' => CardPhoneKind.fax,
            _ => CardPhoneKind.other,
          }),
        );
      }
    }
    final emails = <String>[];
    final rawEmails = j['emails'];
    if (rawEmails is List) {
      for (final e in rawEmails) {
        final s = str(e);
        if (s != null) emails.add(s);
      }
    }
    return BusinessCardDraft(
      source: DraftSource.provider,
      fullName: str(j['fullName']),
      familyName: str(j['familyName']),
      givenName: str(j['givenName']),
      englishName: str(j['englishName']),
      organization: str(j['organization']),
      jobTitle: str(j['jobTitle']),
      department: str(j['department']),
      phones: phones,
      emails: emails,
      website: str(j['website']),
      address: str(j['address']),
    );
  }
}
