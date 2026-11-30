import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/ids/licence_barcode_scanner.dart';
import 'package:hmm_console/features/doc_scan/data/ids/licence_parser.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/driver_licence_type.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

class _Barcodes implements LicenceBarcodeScanner {
  _Barcodes(this.value);
  final String? value;
  @override
  Future<String?> scan(ScanInput input) async => value;
}

final _input = ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg');

void main() {
  group('licenceNumberFromBarcode', () {
    test('barcode value to the printed number', () {
      expect(licenceNumberFromBarcode('A12345678901234'), 'A1234-56789-01234');
      expect(
        licenceNumberFromBarcode('*a1234-56789 01234*'),
        'A1234-56789-01234',
      );
      expect(licenceNumberFromBarcode('123456789012345'), isNull);
      expect(licenceNumberFromBarcode('A1234567890123'), isNull);
    });
  });

  group('parseLicenceText', () {
    test('front text: number, class, dates, province', () {
      final d = parseLicenceText([
        'ONTARIO',
        "DRIVER'S LICENCE",
        '4d NUMBER A1234-56789-01234',
        '3 DOB/DDN 1980/01/02',
        '4a ISS/DÉL 2020/01/15',
        '4b EXP 2025/03/12',
        '9 CLASS/CATÉGORIE G',
      ])!;
      expect(d.number, 'A1234-56789-01234');
      expect(d.licenceClass, 'G');
      expect(d.issuedDate, DateTime(2020, 1, 15));
      expect(d.expiryDate, DateTime(2025, 3, 12));
      expect(d.jurisdiction, 'Ontario');
    });

    test('class on the line below its label', () {
      expect(parseLicenceText(['CLASS/CATÉGORIE', 'G2'])!.licenceClass, 'G2');
    });

    test('unrelated text gives nothing', () {
      expect(parseLicenceText(['hello world']), isNull);
    });
  });

  group('DriverLicenceType', () {
    test('every reader is on-device and AI is never allowed', () {
      final type = DriverLicenceType(_Barcodes(null));
      expect(type.aiPolicy, DocAiPolicy.never);
      for (final m in ReceiptExtractorMode.values) {
        final ctx = ReadContext.memoised(mode: m, ocr: () async => null);
        final readers = type.readers(ctx);
        expect(readers, hasLength(2));
        expect(readers.every((r) => r.kind == ReaderKind.onDevice), isTrue);
      }
    });

    test('merge: the barcode number wins over the text', () {
      const t = DriverLicenceType();
      final m = t.merge(
        const LicenceDraft(number: 'A1111-11111-11111'),
        const LicenceDraft(number: 'B2222-22222-22222', licenceClass: 'G'),
      );
      expect(m.number, 'A1111-11111-11111');
      expect(m.licenceClass, 'G');
    });

    test('the barcode reader gives the number only', () async {
      final type = DriverLicenceType(_Barcodes('A1234-56789-01234'));
      final ctx = ReadContext.memoised(
        mode: ReceiptExtractorMode.onDevice,
        ocr: () async => null,
      );
      final d = await type.readers(ctx).first.read(_input, ctx);
      expect(d!.number, 'A1234-56789-01234');
      expect(d.draftSource, DraftSource.machineReadable);
      expect(d.expiryDate, isNull);
    });
  });
}
