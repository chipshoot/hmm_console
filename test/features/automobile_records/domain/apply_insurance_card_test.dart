import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/automobile_records/domain/apply_insurance_card.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_draft.dart';

final _card = InsuranceCardDraft(
  source: DraftSource.onDeviceParser,
  insurer: 'Maple Mutual',
  policyNumber: 'MM-2',
  effectiveDate: DateTime(2027, 1, 15),
  expiryDate: DateTime(2028, 1, 15),
);

void main() {
  test('an empty form takes all four fields', () {
    final r = applyInsuranceCard(
      current: const InsuranceFormValues(),
      draft: _card,
    );
    expect(r.filled, 4);
    expect(r.values.provider, 'Maple Mutual');
    expect(r.values.policyNumber, 'MM-2');
    expect(r.values.effective, DateTime(2027, 1, 15));
    expect(r.values.expiry, DateTime(2028, 1, 15));
  });

  test('a typed provider is kept', () {
    final r = applyInsuranceCard(
      current: const InsuranceFormValues(provider: 'My Insurer'),
      draft: _card,
    );
    expect(r.values.provider, 'My Insurer');
    expect(r.filled, 3);
  });

  test('renewing: values still as copied are replaced by the card', () {
    final copied = InsuranceFormValues(
      provider: 'Maple Mutual',
      policyNumber: 'MM-1',
      effective: DateTime(2027, 1, 15).toUtc(),
      expiry: DateTime(2028, 1, 14).toUtc(),
    );
    final r = applyInsuranceCard(current: copied, copied: copied, draft: _card);
    expect(r.values.policyNumber, 'MM-2');
    expect(r.values.expiry, DateTime(2028, 1, 15));
    expect(r.filled, 2);
  });

  test('renewing: an expiry the user changed is kept', () {
    final copied = InsuranceFormValues(
      provider: 'Maple Mutual',
      policyNumber: 'MM-1',
      effective: DateTime(2027, 1, 15),
      expiry: DateTime(2028, 1, 14),
    );
    final r = applyInsuranceCard(
      current: InsuranceFormValues(
        provider: 'Maple Mutual',
        policyNumber: 'MM-1',
        effective: DateTime(2027, 1, 15),
        expiry: DateTime(2027, 7, 15),
      ),
      copied: copied,
      draft: _card,
    );
    expect(r.values.expiry, DateTime(2027, 7, 15));
  });

  group('vinMismatch', () {
    test('same VIN, any case: no warning', () {
      expect(vinMismatch('2t3bfrev5kw123456', '2T3BFREV5KW123456'), isFalse);
    });
    test('different VINs warn', () {
      expect(vinMismatch('2T3BFREV5KW123456', '1HGCM82633A004352'), isTrue);
    });
    test('a missing or short VIN never warns', () {
      expect(vinMismatch(null, '1HGCM82633A004352'), isFalse);
      expect(vinMismatch('2T3BFREV5KW123456', null), isFalse);
      expect(vinMismatch('2T3BF', '1HGCM82633A004352'), isFalse);
    });
  });
}
