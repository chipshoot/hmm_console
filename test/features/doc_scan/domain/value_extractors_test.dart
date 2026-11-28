import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/value_extractors.dart';

Object? x(ValueType t, String l, {String? label}) =>
    ValueExtractors.extract(t, l, label: label);

void main() {
  group('money', () {
    test('plain and dollar', () {
      expect(x(ValueType.money, 'TOTAL 70.95'), 70.95);
      expect(x(ValueType.money, 'TOTAL \$63.96'), 63.96);
    });
    test('returns the last amount and keeps the sign', () {
      expect(x(ValueType.money, 'MEMBER DISCOUNT −1.20'), -1.20);
      expect(x(ValueType.money, 'A 1.00 B 2.50'), 2.50);
    });
    test(
      'thousands separator',
      () => expect(x(ValueType.money, 'TOTAL \$1,234.56'), 1234.56),
    );
    test(
      'needs exactly 2 decimals',
      () => expect(x(ValueType.money, 'X 1.5'), isNull),
    );
  });
  group('volume', () {
    test('2 to 3 decimals', () {
      expect(x(ValueType.volume, 'LITRES 45.123 L'), 45.123);
      expect(x(ValueType.volume, 'VOL 12.50'), 12.50);
    });
    test('units', () {
      expect(x(ValueType.volume, '10.500 GAL'), 10.5);
      expect(x(ValueType.volume, '10.500 LITRES'), 10.5);
      expect(x(ValueType.volume, '10.500G'), 10.5);
    });
    test(
      'first match',
      () => expect(x(ValueType.volume, '45.123 L 12.50'), 45.123),
    );
    test('none', () => expect(x(ValueType.volume, 'ABC'), isNull));
  });
  group('unitPrice', () {
    test(
      '3 decimals',
      () => expect(x(ValueType.unitPrice, '@ 1.599 /L'), 1.599),
    );
    test('cents raw', () {
      expect(x(ValueType.unitPrice, 'PRICE 159.9 ¢/L'), 159.9);
      expect(x(ValueType.unitPrice, '159.9 C/L'), 159.9);
      expect(x(ValueType.unitPrice, '159.9¢'), 159.9);
    });
    test('none', () => expect(x(ValueType.unitPrice, 'TOTAL 70.95'), isNull));
  });
  group('date', () {
    test('formats', () {
      expect(x(ValueType.date, '2026-11-25'), DateTime(2026, 11, 25));
      expect(x(ValueType.date, '2026/11/25'), DateTime(2026, 11, 25));
      expect(x(ValueType.date, '11/25/2026'), DateTime(2026, 11, 25));
      expect(x(ValueType.date, '11/25/26'), DateTime(2026, 11, 25));
      expect(x(ValueType.date, '25-Nov-2026'), DateTime(2026, 11, 25));
      expect(x(ValueType.date, 'Nov 25, 2026'), DateTime(2026, 11, 25));
    });
    test(
      'dd/mm when first > 12',
      () => expect(x(ValueType.date, '25/11/2026'), DateTime(2026, 11, 25)),
    );
    test(
      'time included',
      () => expect(
        x(ValueType.date, '11/25/2026 14:32'),
        DateTime(2026, 11, 25, 14, 32),
      ),
    );
    test('none', () => expect(x(ValueType.date, 'NO DATE'), isNull));
  });
  group('text', () {
    test(
      'removes the label',
      () => expect(
        x(ValueType.text, 'PUMP 04 REGULAR', label: 'PUMP 04'),
        'REGULAR',
      ),
    );
    test(
      'case-insensitive',
      () => expect(
        x(ValueType.text, 'Grade: Regular', label: 'grade:'),
        'Regular',
      ),
    );
    test(
      'empty is null',
      () => expect(x(ValueType.text, 'GRADE', label: 'GRADE'), isNull),
    );
  });
  group('integer', () {
    test(
      'keeps leading zeros',
      () => expect(x(ValueType.integer, 'INVOICE 000456'), '000456'),
    );
    test('needs 3 digits', () => expect(x(ValueType.integer, 'NO 12'), isNull));
  });
}
