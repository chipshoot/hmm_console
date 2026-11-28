import 'package:flutter/foundation.dart';

import '../../../../core/llm/contract/contract.dart';
import '../../../../core/llm/llm_client.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/profiles/ai_profile_block.dart';
import '../../domain/read_context.dart';
import '../../domain/receipts/fuel/fuel_receipt_draft.dart';
import '../../domain/scan_input.dart';
import '../llm_receipt_extractor.dart' show defaultReceiptCompress;
import 'fuel_llm_schema.dart';
import 'profile_fuel_reader.dart' show withAcceptedUnitPrice;

/// Reads a fuel receipt through the user's own AI provider. [LlmException]s
/// propagate unchanged.
class LlmFuelReader implements DocReader<FuelReceiptDraft> {
  LlmFuelReader(this._client, {Future<Uint8List> Function(Uint8List)? compress})
    : _compress = compress ?? defaultReceiptCompress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List) _compress;

  @override
  ReaderKind get kind => ReaderKind.ai;

  @override
  Future<FuelReceiptDraft?> read(ScanInput input, ReadContext ctx) async {
    if (input.sensitive) throw const LlmSensitiveRefused();
    final LlmPart part;
    if (input.isPdf) {
      part = DocumentPart(input.bytes);
    } else {
      part = ImagePart(await _compress(input.bytes), 'image/jpeg');
    }
    final response = await _client.complete(
      LlmRequest(
        system: fuelLlmPrompt,
        messages: [
          LlmMessage(role: LlmRole.user, parts: [part]),
        ],
        responseSchema: fuelLlmSchema,
        containsSensitive: input.sensitive,
        maxTokens: 2048,
      ),
      purpose: 'receipts',
    );
    final json = response.json;
    if (json == null) throw const LlmBadResponse('no json');
    // The AI reports the price as printed; a ¢/L price becomes $/L here, as
    // in the on-device readers.
    return withAcceptedUnitPrice(_fromJson(Map<String, dynamic>.from(json)));
  }

  FuelReceiptDraft _fromJson(Map<String, dynamic> j) {
    String? str(Object? v) {
      final s = v is String ? v.trim() : v?.toString();
      return s == null || s.isEmpty ? null : s;
    }

    double? num_(Object? v) => v is num ? v.toDouble() : null;

    final unit = switch (j['volumeUnit']) {
      'L' => VolumeUnit.litre,
      'gal' => VolumeUnit.gallon,
      _ => null,
    };
    final discounts = <FuelDiscount>[];
    final rawDiscounts = j['discounts'];
    if (rawDiscounts is List) {
      for (final e in rawDiscounts) {
        if (e is! Map) continue;
        final amount = num_(e['amount']);
        if (amount == null) continue;
        discounts.add(FuelDiscount(str(e['label']) ?? '', amount.abs()));
      }
    }
    final profile = j['profile'];
    return FuelReceiptDraft(
      source: DraftSource.provider,
      stationName: str(j['stationName']),
      stationAddress: str(j['stationAddress']),
      date: j['date'] is String ? DateTime.tryParse(j['date'] as String) : null,
      volume: num_(j['volume']),
      volumeUnit: unit,
      unitPrice: num_(j['unitPrice']),
      subtotal: num_(j['subtotal']),
      total: num_(j['total']),
      currency: str(j['currency']),
      grade: str(j['grade']),
      receiptNumber: str(j['receiptNumber']),
      discounts: discounts,
      aiProfile: AiProfileBlock.fromJson(
        profile is Map ? Map<String, dynamic>.from(profile) : null,
      ),
    );
  }
}
