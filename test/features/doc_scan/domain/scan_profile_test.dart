import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

void main() {
  test('JSON round trip', () {
    final p = costcoLikeProfile.copyWith(
      stationId: 's1',
      status: ProfileStatus.trusted,
      origin: ProfileOrigin.ai,
      priceInCents: true,
    );
    final back = ScanProfile.fromJson(
      jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
    );
    expect(back.id, p.id);
    expect(back.docType, 'fuelReceipt');
    expect(back.name, 'Costco');
    expect(back.matchKeywords, p.matchKeywords);
    expect(back.fields.keys, p.fields.keys);
    expect(back.fields[FuelField.receiptNumber]!.valueType, ValueType.integer);
    expect(back.fields[FuelField.volume]!.labels, ['LITRES']);
    expect(back.priceInCents, isTrue);
    expect(back.currency, 'CAD');
    expect(back.gradeMap, {'REGULAR': 'Regular'});
    expect(back.stationId, 's1');
    expect(back.discountLabels, ['MEMBER DISCOUNT']);
    expect(back.status, ProfileStatus.trusted);
    expect(back.origin, ProfileOrigin.ai);
  });

  test('fromJson drops a malformed rule and never throws', () {
    final j = costcoLikeProfile.toJson();
    final f = Map<String, dynamic>.from(j['fields'] as Map);
    f['bogusField'] = {
      'labels': ['X'],
      'valueType': 'money',
      'position': 'sameLine',
    };
    f['total'] = {
      'labels': ['T'],
      'valueType': 'nope',
      'position': 'sameLine',
    };
    f['grade'] = {'labels': [], 'valueType': 'text', 'position': 'sameLine'};
    f['date'] = 'garbage';
    f['volume'] = {'labels': 5, 'valueType': 'volume'};
    j['fields'] = f;
    final p = ScanProfile.fromJson(j);
    expect(
      p.fields.keys,
      containsAll([FuelField.unitPrice, FuelField.subtotal]),
    );
    expect(p.fields.containsKey(FuelField.total), isFalse);
    expect(p.fields.containsKey(FuelField.grade), isFalse);
    expect(p.fields.containsKey(FuelField.date), isFalse);
    expect(p.fields.containsKey(FuelField.volume), isFalse);
  });

  test('missing or unknown status means draft', () {
    final j = costcoLikeProfile.toJson()..remove('status');
    expect(ScanProfile.fromJson(j).status, ProfileStatus.draft);
    j['status'] = 'weird';
    expect(ScanProfile.fromJson(j).status, ProfileStatus.draft);
  });

  test('toJson holds no receipt values', () {
    final s = jsonEncode(costcoLikeProfile.toJson());
    for (final v in ['72.15', '70.95', '45.123', '000456']) {
      expect(s.contains(v), isFalse, reason: v);
    }
  });

  test('ProfileUsage round trip and none', () {
    final u = ProfileUsage(
      successCount: 3,
      failStreak: 1,
      replayMatches: 2,
      lastUsed: DateTime.utc(2026, 11, 1),
    );
    final b = ProfileUsage.fromJson(u.toJson());
    expect(b.successCount, 3);
    expect(b.failStreak, 1);
    expect(b.replayMatches, 2);
    expect(b.lastUsed, DateTime.utc(2026, 11, 1));
    const n = ProfileUsage.none();
    expect(n.successCount, 0);
    expect(n.lastUsed, isNull);
    expect(ProfileUsage.fromJson(const {}).failStreak, 0);
  });
}
