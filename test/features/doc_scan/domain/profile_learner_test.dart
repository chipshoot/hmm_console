import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/ai_profile_block.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/profile_learner.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_saved_values.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

FuelSavedValues saved({
  double? volume,
  double? unitPrice,
  double? total,
  double? subtotal,
  DateTime? date,
  String grade = '',
  String? stationId,
  String? receiptNumber,
}) => FuelSavedValues(
  values: {
    FuelField.volume: volume,
    FuelField.unitPrice: unitPrice,
    FuelField.total: total,
    FuelField.subtotal: subtotal,
    FuelField.date: date,
    FuelField.receiptNumber: receiptNumber,
  },
  grade: grade,
  stationId: stationId,
);

void main() {
  final learner = ProfileLearner(newId: () => 'new-id');

  test('fromAi makes a draft ai profile with typed rules', () {
    final p = learner.fromAi(
      costcoLike,
      const AiProfileBlock(
        name: 'Costco gas',
        keywords: ['COSTCO'],
        labels: {
          FuelField.volume: ['LITRES'],
          FuelField.unitPrice: ['PRICE/L'],
          FuelField.total: ['TOTAL'],
          FuelField.date: ['DATE'],
          FuelField.grade: ['PUMP'],
          FuelField.receiptNumber: ['INVOICE'],
        },
        priceInCents: true,
        discountLabels: ['MEMBER DISCOUNT'],
      ),
    );
    expect(p.id, 'new-id');
    expect(p.status, ProfileStatus.draft);
    expect(p.origin, ProfileOrigin.ai);
    expect(p.docType, 'fuelReceipt');
    expect(p.name, 'Costco gas');
    expect(p.matchKeywords, ['COSTCO']);
    expect(p.priceInCents, isTrue);
    expect(p.discountLabels, ['MEMBER DISCOUNT']);
    expect(p.fields[FuelField.volume]!.valueType, ValueType.volume);
    expect(p.fields[FuelField.unitPrice]!.valueType, ValueType.unitPrice);
    expect(p.fields[FuelField.total]!.valueType, ValueType.money);
    expect(p.fields[FuelField.date]!.valueType, ValueType.date);
    expect(p.fields[FuelField.grade]!.valueType, ValueType.text);
    expect(p.fields[FuelField.receiptNumber]!.valueType, ValueType.integer);
    expect(p.fields[FuelField.volume]!.position, RulePosition.sameLine);
    expect(p.fields[FuelField.volume]!.labels, ['LITRES']);
  });

  test('fromAi name falls back to the first non-numeric line', () {
    final p = learner.fromAi(
      const OcrText(['12.50', 'SOME STATION', 'X']),
      const AiProfileBlock(),
    );
    expect(p.name, 'SOME STATION');
  });

  test('fromSave learns fields whose value is on exactly one line', () {
    final p = learner.fromSave(
      costcoLike,
      saved(volume: 45.123, unitPrice: 1.599, total: 70.95),
    )!;
    expect(p.origin, ProfileOrigin.device);
    expect(p.status, ProfileStatus.draft);
    expect(p.matchKeywords, ['COSTCO WHOLESALE']);
    expect(
      p.fields.keys,
      containsAll([FuelField.volume, FuelField.unitPrice, FuelField.total]),
    );
    expect(p.fields[FuelField.volume]!.labels, ['LITRES']);
    expect(p.fields[FuelField.unitPrice]!.labels, ['PRICE/L']);
    expect(p.fields[FuelField.total]!.labels, ['TOTAL']);
  });

  test('fromSave learns only the store header as keyword', () {
    final p = learner.fromSave(petroLike, saved(unitPrice: 1.599))!;
    expect(p.matchKeywords, ['PETRO-CANADA']);
    const generic = OcrText(['ACME FUEL', 'GAS REG', 'TOTAL 50.00']);
    final q = learner.fromSave(generic, saved(total: 50.0))!;
    expect(q.matchKeywords, ['ACME FUEL']);
  });

  test('fromSave stores the station id', () {
    final p = learner.fromSave(
      costcoLike,
      saved(total: 70.95, stationId: 'st-1'),
    )!;
    expect(p.stationId, 'st-1');
  });

  test('fromSave skips a value printed on two lines', () {
    const twice = OcrText(['ACME FUEL', 'TOTAL 50.00', 'VISA 50.00']);
    final p = learner.fromSave(twice, saved(total: 50.0, volume: null));
    expect(p, isNull);
  });

  test('fromSave detects cents (159.9 for 1.599) and sets priceInCents', () {
    final p = learner.fromSave(petroLike, saved(unitPrice: 1.599))!;
    expect(p.priceInCents, isTrue);
    expect(p.fields[FuelField.unitPrice]!.labels, ['PRICE']);
  });

  test('fromSave with no header returns null', () {
    expect(learner.fromSave(noHeader, saved(volume: 40)), isNull);
    expect(learner.fromSave(noHeader, saved(total: 45.0)), isNull);
  });

  test('fromSave with nothing learnable returns null', () {
    expect(learner.fromSave(costcoLike, saved(total: 99.99)), isNull);
  });

  test('fromSave uses the previous line for a label-less value', () {
    final p = learner.fromSave(
      costcoLike,
      saved(date: DateTime(2026, 11, 25)),
    )!;
    expect(p.fields[FuelField.date]!.labels, ['GAS STATION']);
  });

  test('fromSave profile holds no saved values', () {
    final p = learner.fromSave(
      costcoLike,
      saved(volume: 45.123, unitPrice: 1.599, total: 70.95),
    )!;
    final json = jsonEncode(p.toJson());
    for (final v in ['45.123', '1.599', '70.95', '45.12']) {
      expect(json, isNot(contains(v)));
    }
  });

  group('afterSave', () {
    final good = saved(volume: 45.123, unitPrice: 1.599, total: 70.95);

    test('replay match + aiAgreed -> trusted', () {
      final u = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        good,
        aiAgreed: true,
        usage: const ProfileUsage.none(),
      );
      expect(u.replayMatched, isTrue);
      expect(u.profile.status, ProfileStatus.trusted);
      expect(u.definitionChanged, isTrue);
    });

    test('replay match, no AI: first stays draft, second trusts', () {
      final first = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        good,
        aiAgreed: false,
        usage: const ProfileUsage.none(),
      );
      expect(first.replayMatched, isTrue);
      expect(first.profile.status, ProfileStatus.draft);
      expect(first.definitionChanged, isFalse);
      final second = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        good,
        aiAgreed: false,
        usage: const ProfileUsage(replayMatches: 1),
      );
      expect(second.profile.status, ProfileStatus.trusted);
    });

    test('disagreeing rules dropped, still draft', () {
      final u = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        saved(volume: 45.123, total: 12.34),
        aiAgreed: true,
        usage: const ProfileUsage(replayMatches: 5),
      );
      expect(u.replayMatched, isFalse);
      expect(u.definitionChanged, isTrue);
      expect(u.profile.status, ProfileStatus.draft);
      expect(u.profile.fields.containsKey(FuelField.total), isFalse);
      expect(u.profile.fields.containsKey(FuelField.volume), isTrue);
    });

    test('nothing compared is not a match', () {
      final u = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        saved(),
        aiAgreed: true,
        usage: const ProfileUsage(replayMatches: 5),
      );
      expect(u.replayMatched, isFalse);
      expect(u.profile.status, ProfileStatus.draft);
    });

    test(
      'grade correction updates gradeMap; station change sets stationId',
      () {
        final u = learner.afterSave(
          costcoLikeProfile.copyWith(stationId: 'old'),
          costcoLike,
          saved(total: 70.95, grade: 'Premium', stationId: 'new'),
          aiAgreed: false,
          usage: const ProfileUsage.none(),
        );
        expect(u.profile.gradeMap['REGULAR'], 'Premium');
        expect(u.profile.stationId, 'new');
        expect(u.definitionChanged, isTrue);
        expect(u.profile.fields.containsKey(FuelField.grade), isTrue);
      },
    );

    test('matching grade leaves the map alone', () {
      final u = learner.afterSave(
        costcoLikeProfile,
        costcoLike,
        saved(total: 70.95, grade: 'Regular'),
        aiAgreed: false,
        usage: const ProfileUsage.none(),
      );
      expect(u.profile.gradeMap, {'REGULAR': 'Regular'});
      expect(u.definitionChanged, isFalse);
    });
  });

  test('afterFailedCheck demotes on the third consecutive failure only', () {
    final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);
    final a = learner.afterFailedCheck(
      trusted,
      const ProfileUsage(failStreak: 1),
    );
    expect(a.profile.status, ProfileStatus.trusted);
    expect(a.definitionChanged, isFalse);
    final b = learner.afterFailedCheck(
      trusted,
      const ProfileUsage(failStreak: 2),
    );
    expect(b.profile.status, ProfileStatus.draft);
    expect(b.definitionChanged, isTrue);
    final c = learner.afterFailedCheck(
      costcoLikeProfile,
      const ProfileUsage(failStreak: 9),
    );
    expect(c.definitionChanged, isFalse);
  });

  group('fuelValuesAgree', () {
    test('tolerances and normalisation', () {
      expect(fuelValuesAgree(FuelField.total, 70.95, 70.954), isTrue);
      expect(fuelValuesAgree(FuelField.total, 70.95, 70.96), isFalse);
      expect(fuelValuesAgree(FuelField.volume, 45.123, 45.13), isTrue);
      expect(fuelValuesAgree(FuelField.volume, 45.123, 45.2), isFalse);
      expect(fuelValuesAgree(FuelField.unitPrice, 1.599, 1.61), isFalse);
      expect(fuelValuesAgree(FuelField.stationName, ' acme ', 'ACME'), isTrue);
      expect(fuelValuesAgree(FuelField.receiptNumber, '0004', '0005'), isFalse);
      expect(
        fuelValuesAgree(
          FuelField.date,
          DateTime(2026, 11, 25, 9),
          DateTime(2026, 11, 25, 23),
        ),
        isTrue,
      );
      expect(
        fuelValuesAgree(
          FuelField.date,
          DateTime(2026, 11, 25),
          DateTime(2026, 11, 26),
        ),
        isFalse,
      );
      expect(fuelValuesAgree(FuelField.total, null, 1.0), isFalse);
    });
  });
}
