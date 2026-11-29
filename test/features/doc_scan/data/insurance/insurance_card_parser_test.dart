import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/insurance/insurance_card_parser.dart';

void main() {
  test('an English card gives every field', () {
    final d = parseInsuranceCardText([
      'ONTARIO LIABILITY INSURANCE CARD',
      'Insurer: Maple Mutual Insurance',
      'Policy No: MM-123456-01',
      'Effective Date: 2026-12-01',
      'Expiry Date: 2027-12-01',
      '2019 TOYOTA RAV4',
      'VIN 2T3BFREV5KW123456',
    ])!;
    expect(d.insurer, 'Maple Mutual Insurance');
    expect(d.policyNumber, 'MM-123456-01');
    expect(d.effectiveDate, DateTime(2026, 12, 1));
    expect(d.expiryDate, DateTime(2027, 12, 1));
    expect(d.vehicleYear, '2019');
    expect(d.vehicleMake, 'TOYOTA');
    expect(d.vehicleModel, 'RAV4');
    expect(d.vin, '2T3BFREV5KW123456');
  });

  test('bilingual labels read day-first', () {
    final d = parseInsuranceCardText([
      'N° de police / Policy No. 998877',
      "Date d'effet / Effective 01/12/2026",
      "Date d'expiration / Expiry 01/12/2027",
    ])!;
    expect(d.policyNumber, '998877');
    expect(d.effectiveDate, DateTime(2026, 12, 1));
    expect(d.expiryDate, DateTime(2027, 12, 1));
  });

  test('the same dates with English-only labels read month-first', () {
    final d = parseInsuranceCardText([
      'Policy Number: 998877',
      'Effective 01/12/2026',
      'Expiry 01/12/2027',
    ])!;
    expect(d.effectiveDate, DateTime(2026, 1, 12));
    expect(d.expiryDate, DateTime(2027, 1, 12));
  });

  test('a first number over 12 settles day-first', () {
    final d = parseInsuranceCardText([
      'Policy No: A1',
      'Effective 13/06/2026',
      'Expiry 13/06/2027',
    ])!;
    expect(d.effectiveDate, DateTime(2026, 6, 13));
    expect(d.expiryDate, DateTime(2027, 6, 13));
  });

  test('month names', () {
    final d = parseInsuranceCardText([
      'Policy No: A1',
      'Effective Jan 15 2027',
      'Expiry Jan 15, 2028',
    ])!;
    expect(d.effectiveDate, DateTime(2027, 1, 15));
    expect(d.expiryDate, DateTime(2028, 1, 15));
  });

  test('dates no reading makes sense of stay blank', () {
    final d = parseInsuranceCardText([
      'Policy No: A1',
      'Effective 05/06/2027',
      'Expiry 06/05/2027',
    ])!;
    expect(d.policyNumber, 'A1');
    expect(d.effectiveDate, isNull);
    expect(d.expiryDate, isNull);
  });

  test('a VIN is 17 characters without I, O or Q', () {
    expect(
      parseInsuranceCardText(['Policy No: A1', 'VIN 2T3BFREV5KW12345O'])!.vin,
      isNull,
    );
    expect(
      parseInsuranceCardText(['Policy No: A1', 'VIN 2T3BFREV5KW1234'])!.vin,
      isNull,
    );
  });

  test('a policy number on the line after its label', () {
    final d = parseInsuranceCardText(['Policy Number', 'PN-55'])!;
    expect(d.policyNumber, 'PN-55');
  });

  test('nothing card-like gives null', () {
    expect(parseInsuranceCardText(const []), isNull);
    expect(parseInsuranceCardText(['Hello world', 'Thank you']), isNull);
  });

  group('both dates on one line', () {
    test('label: value label: value', () {
      final d = parseInsuranceCardText([
        'Policy No: A1',
        'Effective Date: 2026-12-01  Expiry Date: 2027-12-01',
      ])!;
      expect(d.effectiveDate, DateTime(2026, 12, 1));
      expect(d.expiryDate, DateTime(2027, 12, 1));
    });

    test('a header row with the values on the next line', () {
      final d = parseInsuranceCardText([
        'Policy No: A1',
        "Effective Date / Date d'effet   Expiry Date / Date d'expiration",
        '2026-12-01   2027-12-01',
      ])!;
      expect(d.effectiveDate, DateTime(2026, 12, 1));
      expect(d.expiryDate, DateTime(2027, 12, 1));
    });
  });

  test('an expiry not after the effective date is not trusted', () {
    final d = parseInsuranceCardText([
      'Policy No: A1',
      'Effective Date: 2027-12-01',
      'Expiry Date: 2026-12-01',
    ])!;
    expect(d.effectiveDate, isNull);
    expect(d.expiryDate, isNull);
  });

  group('a single numeric date', () {
    test('is left blank when day and month could swap', () {
      final d = parseInsuranceCardText(['Policy No: A1', 'Expiry 03/04/2027'])!;
      expect(d.expiryDate, isNull);
    });
    test('is read when one number is over 12', () {
      final d = parseInsuranceCardText(['Policy No: A1', 'Expiry 13/04/2027'])!;
      expect(d.expiryDate, DateTime(2027, 4, 13));
    });
  });
}
