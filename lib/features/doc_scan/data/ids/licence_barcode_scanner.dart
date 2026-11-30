import 'dart:io';

import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart'
    as mlkit;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/util/uuid.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/ids/driver_licence_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'licence_parser.dart';

/// Finds the licence number barcode on the back of a licence. Ontario
/// prints a Code 39 barcode holding the number only (1 letter + 14 digits).
abstract interface class LicenceBarcodeScanner {
  /// The licence number in printed form (`A1234-56789-01234`); null when
  /// the photo has no licence number barcode.
  Future<String?> scan(ScanInput input);
}

/// ML Kit's barcode scanner, on the phone. The photo touches disk only for
/// ML Kit (it needs a file) and is deleted straight after.
class MlKitLicenceBarcodeScanner implements LicenceBarcodeScanner {
  const MlKitLicenceBarcodeScanner();

  @override
  Future<String?> scan(ScanInput input) async {
    if (input.isPdf) return null;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'licence-bc-${generateUuid()}.jpg'));
    await file.writeAsBytes(input.bytes);
    final scanner = mlkit.BarcodeScanner(
      formats: [
        mlkit.BarcodeFormat.code39,
        mlkit.BarcodeFormat.code128,
        mlkit.BarcodeFormat.code93,
        mlkit.BarcodeFormat.pdf417,
      ],
    );
    try {
      final found = await scanner.processImage(
        mlkit.InputImage.fromFilePath(file.path),
      );
      for (final b in found) {
        final n = licenceNumberFromBarcode(b.rawValue ?? '');
        if (n != null) return n;
      }
      return null;
    } finally {
      await scanner.close();
      if (await file.exists()) await file.delete();
    }
  }
}

/// The number from the licence's barcode: exact, so it outranks the text.
class LicenceBarcodeReader implements DocReader<LicenceDraft> {
  const LicenceBarcodeReader(this._scanner);

  final LicenceBarcodeScanner _scanner;

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<LicenceDraft?> read(ScanInput input, ReadContext ctx) async {
    final number = await _scanner.scan(input);
    if (number == null) return null;
    return LicenceDraft(
      number: number,
      draftSource: DraftSource.machineReadable,
    );
  }
}
