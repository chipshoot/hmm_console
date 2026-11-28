import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/ai_profile_block.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_checks.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';

FuelReceiptDraft d({
  double? v,
  double? p,
  double? sub,
  double? tot,
  List<FuelDiscount> disc = const [],
}) => FuelReceiptDraft(
  source: DraftSource.onDeviceParser,
  volume: v,
  unitPrice: p,
  subtotal: sub,
  total: tot,
  discounts: disc,
);

void main() {
  group('fuelChecks', () {
    test('passes within 0.5 %', () {
      expect(
        fuelChecks(d(v: 45.123, p: 1.599, sub: 72.15)).result.passed,
        isTrue,
      );
    });
    test('absolute floor 0.02 for small amounts', () {
      expect(fuelChecks(d(v: 1.0, p: 1.599, tot: 1.61)).result.passed, isTrue);
    });
    test('fails outside tolerance with volumeTimesPrice', () {
      expect(fuelChecks(d(v: 45.123, p: 1.599, sub: 75.00)).result.problems, [
        'volumeTimesPrice',
      ]);
    });
    test('uses total when no subtotal', () {
      expect(fuelChecks(d(v: 40, p: 1.5, tot: 60)).result.passed, isTrue);
    });
    test('cents per litre with no subtotal accepted as 1.599, usedCents', () {
      final c = fuelChecks(d(v: 45.123, p: 159.9, tot: 72.15));
      expect(c.result.passed, isTrue);
      expect(c.acceptedUnitPrice, closeTo(1.599, 1e-9));
      expect(c.usedCents, isTrue);
    });
    test('plain price is not flagged as cents', () {
      final c = fuelChecks(d(v: 40, p: 1.5, tot: 60));
      expect(c.usedCents, isFalse);
      expect(c.acceptedUnitPrice, 1.5);
    });
    test('discounts: subtotal - sum is about total within 0.02', () {
      expect(
        fuelChecks(
          d(
            v: 40,
            p: 1.5,
            sub: 60,
            tot: 58.80,
            disc: [FuelDiscount('Member', 1.20)],
          ),
        ).result.passed,
        isTrue,
      );
      expect(
        fuelChecks(
          d(
            v: 40,
            p: 1.5,
            sub: 60,
            tot: 58.00,
            disc: [FuelDiscount('Member', 1.20)],
          ),
        ).result.problems,
        contains('discountsDontAddUp'),
      );
    });
    test('missing pieces report codes', () {
      expect(
        fuelChecks(d(v: null, p: 1.5, tot: 60)).result.problems,
        contains('missingVolume'),
      );
      expect(
        fuelChecks(d(v: 40, p: null, tot: 60)).result.problems,
        contains('missingUnitPrice'),
      );
      expect(
        fuelChecks(d(v: 40, p: 1.5)).result.problems,
        contains('missingAmount'),
      );
    });
  });

  group('FuelReceiptDraft', () {
    test('isEmpty, draftSource, copyWith', () {
      const e = FuelReceiptDraft(source: DraftSource.profile);
      expect(e.isEmpty, isTrue);
      expect(e.draftSource, DraftSource.profile);
      final c = e.copyWith(volume: 3);
      expect(c.isEmpty, isFalse);
      expect(c.copyWith().volume, 3);
      expect(e.copyWith(discounts: [FuelDiscount('x', 1)]).isEmpty, isFalse);
    });
    test('mergeFuel fills gaps, never overwrites', () {
      final primary = FuelReceiptDraft(
        source: DraftSource.profile,
        volume: 10,
        discounts: const [],
      );
      final fallback = FuelReceiptDraft(
        source: DraftSource.cloudAi,
        volume: 99,
        total: 20,
        stationName: 'S',
        discounts: [FuelDiscount('M', 1)],
        profileId: 'p1',
        aiProfile: AiProfileBlock(name: 'n'),
      );
      final m = mergeFuel(primary, fallback);
      expect(m.volume, 10);
      expect(m.total, 20);
      expect(m.stationName, 'S');
      expect(m.discounts.single.label, 'M');
      expect(m.source, DraftSource.profile);
      expect(m.profileId, 'p1');
      expect(m.aiProfile?.name, 'n');
    });
  });

  group('AiProfileBlock', () {
    test('null gives empty', () {
      final b = AiProfileBlock.fromJson(null);
      expect(b.isEmpty, isTrue);
      expect(b.priceInCents, isFalse);
    });
    test('drops bad labels, keeps good', () {
      final b = AiProfileBlock.fromJson({
        'name': 'Shell',
        'keywords': ['shell', 3, 'sh'],
        'labels': {
          'volume': ['Litres', 5],
          'bogus': ['x'],
          'total': 'notAList',
          'unitPrice': ['Price'],
        },
        'priceInCents': true,
        'discountLabels': ['Member', null],
        'extra': 1,
      });
      expect(b.name, 'Shell');
      expect(b.keywords, ['shell', 'sh']);
      expect(b.labels, {
        FuelField.volume: ['Litres'],
        FuelField.unitPrice: ['Price'],
      });
      expect(b.priceInCents, isTrue);
      expect(b.discountLabels, ['Member']);
      expect(b.isEmpty, isFalse);
    });
  });
}
