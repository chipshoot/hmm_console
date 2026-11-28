import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/util/uuid.dart';
import '../domain/ocr_text.dart';
import '../domain/scan_input.dart';

/// ML Kit (on-device) text recognition. Images only.
class MlKitTextRecognizer implements TextRecognizer {
  const MlKitTextRecognizer();

  @override
  Future<OcrText?> recognize(ScanInput input) async {
    if (input.isPdf) return null;
    final text = await recognizeRaw(input.bytes);
    if (text.trim().isEmpty) return null;
    return OcrText.fromRaw(text);
  }

  /// Raw recognised text. Writes a temp file (deleted afterwards so receipt
  /// images don't linger on disk in the "private" on-device mode).
  static Future<String> recognizeRaw(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    // Unique name so equal-size receipts don't collide.
    final file = File(p.join(dir.path, 'receipt-ocr-${generateUuid()}.jpg'));
    await file.writeAsBytes(bytes);
    final recognizer = mlkit.TextRecognizer(
      script: mlkit.TextRecognitionScript.latin,
    );
    try {
      final result = await recognizer.processImage(
        mlkit.InputImage.fromFilePath(file.path),
      );
      return result.text;
    } finally {
      await recognizer.close();
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
