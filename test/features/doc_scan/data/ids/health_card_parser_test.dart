import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/ids/health_card_parser.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/health_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';

void main() {
  group('parseHealthCardText', () {
    test('number with spaces and the version code on the same line', () {
      final d = parseHealthCardText([
        'ONTARIO',
        'JANE Q DOE',
        '1234 567 890 AB',
      ])!;
      expect(d.number, '1234567890');
      expect(d.versionCode, 'AB');
      expect(d.province, 'Ontario');
    });

    test('dashes and a dash before the version code', () {
      final d = parseHealthCardText(['1234-567-890-XY'])!;
      expect(d.number, '1234567890');
      expect(d.versionCode, 'XY');
    });

    test('issued and expiry dates by their labels', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DÉL 2024-05-12',
        'EXP/EXP 2029-05-12',
      ])!;
      expect(d.issuedDate, DateTime(2024, 5, 12));
      expect(d.expiryDate, DateTime(2029, 5, 12));
    });

    test('a month-name expiry', () {
      final d = parseHealthCardText(['1234 567 890 AB', 'EXP 12-MAY-2029'])!;
      expect(d.expiryDate, DateTime(2029, 5, 12));
    });

    test('nine or eleven digits are not a health number', () {
      expect(parseHealthCardText(['123 456 789'])?.number, isNull);
      expect(parseHealthCardText(['1234 567 890 1'])?.number, isNull);
    });

    test('unrelated text gives nothing', () {
      expect(parseHealthCardText(['Hello', 'world']), isNull);
      expect(parseHealthCardText(const []), isNull);
    });
  });

  group('layouts seen on real cards', () {
    test('spaced dashes between groups', () {
      final d = parseHealthCardText(['1234 - 567 - 890 - AB'])!;
      expect(d.number, '1234567890');
      expect(d.versionCode, 'AB');
    });

    test('version code joined to the number', () {
      final d = parseHealthCardText(['1234 567 890AB'])!;
      expect(d.number, '1234567890');
      expect(d.versionCode, 'AB');
    });

    test('issued and expiry on one line take their own dates', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DÉL 2020-02-05 EXP/EXP 2025-01-31',
      ])!;
      expect(d.issuedDate, DateTime(2020, 2, 5));
      expect(d.expiryDate, DateTime(2025, 1, 31));
    });

    test('a birth date earlier on the line is not the expiry', () {
      final d = parseHealthCardText([
        'BORN/NÉ(E) LE 1980-01-31 EXP/EXP 2025-01-31',
      ])!;
      expect(d.expiryDate, DateTime(2025, 1, 31));
      expect(d.issuedDate, isNull);
    });

    test('labels on one line, dates on the next', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DÉL      EXP/EXP',
        '2020-02-05   2025-01-31',
      ])!;
      expect(d.issuedDate, DateTime(2020, 2, 5));
      expect(d.expiryDate, DateTime(2025, 1, 31));
    });
  });

  group('dates without usable labels', () {
    test('birth, issue and expiry by their order in time', () {
      final d = parseHealthCardText([
        '2029-05-12',
        '1234 567 890 AB',
        '1980-01-31',
        'ISS/DÉL',
        '2024-05-12',
        'EXP/EXP',
      ])!;
      expect(d.expiryDate, DateTime(2029, 5, 12));
      expect(d.issuedDate, DateTime(2024, 5, 12));
    });

    test('birth and expiry only: no issue date is guessed', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        '1980-01-31',
        '2029-05-12',
      ])!;
      expect(d.expiryDate, DateTime(2029, 5, 12));
      expect(d.issuedDate, isNull);
    });
  });

  group('dates below their labels, as the phone reads them', () {
    test('en or em dashes between the parts', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DEL',
        '2021–03–15',
        'EXP/EXP',
        '2026—03—15',
      ])!;
      expect(d.issuedDate, DateTime(2021, 3, 15));
      expect(d.expiryDate, DateTime(2026, 3, 15));
    });

    test('spaces between the parts', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DEL',
        '2021 03 15',
        'EXP/EXP',
        '2026 03 15',
      ])!;
      expect(d.issuedDate, DateTime(2021, 3, 15));
      expect(d.expiryDate, DateTime(2026, 3, 15));
      expect(d.number, '1234567890');
    });

    test('a stray space beside a dash', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'ISS/DEL',
        '2021-03- 15',
        'EXP/EXP',
        '2026 -03-15',
      ])!;
      expect(d.issuedDate, DateTime(2021, 3, 15));
      expect(d.expiryDate, DateTime(2026, 3, 15));
    });

    test('birth label in the same row: each date goes to its own label', () {
      final d = parseHealthCardText([
        '1234 567 890 AB',
        'DOB/DDN   ISS/DEL   EXP/EXP',
        '1980-01-02   2021-03-15   2026-03-15',
      ])!;
      expect(d.issuedDate, DateTime(2021, 3, 15));
      expect(d.expiryDate, DateTime(2026, 3, 15));
    });
  });

  group('HealthCardType', () {
    const type = HealthCardType();

    test('an ID card: sensitive, never AI, front and back', () {
      expect(type.id, 'healthCard');
      expect(type.sensitiveImages, isTrue);
      expect(type.aiPolicy, DocAiPolicy.never);
      expect(type.pagePlan.maxPages, 2);
    });

    test('no AI reader in any mode', () {
      for (final m in ReceiptExtractorMode.values) {
        final ctx = ReadContext.memoised(mode: m, ocr: () async => null);
        expect(type.readers(ctx).any((r) => r.kind == ReaderKind.ai), isFalse);
        expect(type.readers(ctx), isNotEmpty);
      }
    });
  });
}
