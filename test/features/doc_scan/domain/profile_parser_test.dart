import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/profile_parser.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_checks.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

void main() {
  test(
    'costcoLike parses volume, price, subtotal, total, discount, grade, receipt #',
    () {
      final d = ProfileParser().parse(costcoLike, costcoLikeProfile)!;
      expect(d.volume, 45.123);
      expect(d.unitPrice, 1.599);
      expect(d.subtotal, 72.15);
      expect(d.total, 70.95);
      expect(d.discounts.single.amount, 1.20);
      expect(d.discounts.single.label, 'MEMBER DISCOUNT');
      expect(d.receiptNumber, '000456');
      expect(d.grade, 'Regular');
      expect(d.currency, 'CAD');
      expect(d.volumeUnit, VolumeUnit.litre);
      expect(d.draftSource, DraftSource.profile);
      expect(d.profileId, 'p-costco');
      expect(d.rawText, costcoLike.lines.join('\n'));
      expect(fuelChecks(d).result.passed, isTrue);
    },
  );

  test(
    'petroLike with priceInCents divides by 100 and maps REG to Regular',
    () {
      final d = ProfileParser().parse(petroLike, petroLikeProfile)!;
      expect(d.unitPrice, closeTo(1.599, 1e-9));
      expect(d.volume, 40.0);
      expect(d.total, 63.96);
      expect(d.grade, 'Regular');
    },
  );

  test('unmapped grade passes through', () {
    final d = ProfileParser().parse(
      petroLike,
      petroLikeProfile.copyWith(gradeMap: const {}),
    )!;
    expect(d.grade, 'REG');
  });

  test('gallon unit detected', () {
    final d = ProfileParser().parse(
      const OcrText(['VOLUME 10.500 GAL']),
      petroLikeProfile,
    )!;
    expect(d.volumeUnit, VolumeUnit.gallon);
  });

  test('nextLine rule reads the line below', () {
    final prof = costcoLikeProfile.copyWith(
      fields: const {
        FuelField.total: FieldRule(
          labels: ['TOTAL'],
          valueType: ValueType.money,
          position: RulePosition.nextLine,
        ),
      },
    );
    final d = ProfileParser().parse(
      const OcrText(['TOTAL', '12.34', 'OTHER 99.99']),
      prof,
    )!;
    expect(d.total, 12.34);
  });

  test('value on the next line when the label line has none', () {
    final d = ProfileParser().parse(
      const OcrText(['TOTAL', '12.34']),
      costcoLikeProfile,
    )!;
    expect(d.total, 12.34);
  });

  test('reads after the label before the whole line', () {
    final d = ProfileParser().parse(
      const OcrText(['5.00 TOTAL 12.34']),
      costcoLikeProfile.copyWith(
        fields: const {
          FuelField.total: FieldRule(
            labels: ['TOTAL'],
            valueType: ValueType.money,
          ),
        },
      ),
    )!;
    expect(d.total, 12.34);
  });

  test('no rule hits -> null', () {
    expect(ProfileParser().parse(noHeader, costcoLikeProfile), isNull);
  });
}
