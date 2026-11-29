import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_checks.dart';
import 'package:hmm_console/features/doc_scan/domain/insurance/insurance_card_draft.dart';

void main() {
  test('passes with a policy number and an expiry date', () {
    final r = insuranceCardCheck(
      InsuranceCardDraft(
        source: DraftSource.onDeviceParser,
        policyNumber: 'A1',
        expiryDate: DateTime(2027, 1, 1),
      ),
    );
    expect(r.passed, isTrue);
  });

  test('fails without an expiry date', () {
    final r = insuranceCardCheck(
      const InsuranceCardDraft(
        source: DraftSource.onDeviceParser,
        policyNumber: 'A1',
      ),
    );
    expect(r.passed, isFalse);
    expect(r.problems, ['noExpiryDate']);
  });

  test('fails without a policy number', () {
    final r = insuranceCardCheck(
      InsuranceCardDraft(
        source: DraftSource.onDeviceParser,
        expiryDate: DateTime(2027, 1, 1),
      ),
    );
    expect(r.problems, ['noPolicyNumber']);
  });

  test('merge keeps the primary and fills gaps from the fallback', () {
    final m = mergeInsuranceCards(
      const InsuranceCardDraft(
        source: DraftSource.provider,
        policyNumber: 'A1',
        insurer: 'Maple',
      ),
      InsuranceCardDraft(
        source: DraftSource.onDeviceParser,
        policyNumber: 'B2',
        vin: '2T3BFREV5KW123456',
        expiryDate: DateTime(2027, 1, 1),
      ),
    );
    expect(m.source, DraftSource.provider);
    expect(m.policyNumber, 'A1');
    expect(m.insurer, 'Maple');
    expect(m.vin, '2T3BFREV5KW123456');
    expect(m.expiryDate, DateTime(2027, 1, 1));
  });
}
