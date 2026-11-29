import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/util/uuid.dart';
import '../domain/ocr_text.dart';
import '../domain/scan_input.dart';

/// ML Kit (on-device) text recognition. Images only.
class MlKitTextRecognizer implements TextRecognizer {
  const MlKitTextRecognizer({this.script = mlkit.TextRecognitionScript.latin});

  /// Receipts read Latin; business cards read Chinese, whose model also
  /// reads Latin letters.
  final mlkit.TextRecognitionScript script;

  @override
  Future<OcrText?> recognize(ScanInput input) async {
    if (input.isPdf) return null;
    final text = await recognizeRaw(input.bytes, script: script);
    if (text.trim().isEmpty) return null;
    return OcrText.fromRaw(text);
  }

  /// The photo with its rotation applied to the pixels. iPhone camera
  /// photos are stored sideways with a rotation tag; line positions are only
  /// reliable rows on an upright image. Never scales (the bounds exceed any
  /// camera photo); on failure the original bytes are read.
  static Future<Uint8List> _upright(Uint8List bytes) async {
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 8192,
        minHeight: 8192,
        quality: 95,
        format: CompressFormat.jpeg,
        autoCorrectionAngle: true,
        keepExif: false,
      );
    } catch (_) {
      return bytes;
    }
  }

  /// Recognised text, one printed row per line. Writes a temp file (deleted afterwards so receipt
  /// images don't linger on disk in the "private" on-device mode).
  static Future<String> recognizeRaw(
    Uint8List bytes, {
    mlkit.TextRecognitionScript script = mlkit.TextRecognitionScript.latin,
  }) async {
    final dir = await getTemporaryDirectory();
    // Unique name so equal-size receipts don't collide.
    final file = File(p.join(dir.path, 'receipt-ocr-${generateUuid()}.jpg'));
    await file.writeAsBytes(await _upright(bytes));
    final recognizer = mlkit.TextRecognizer(script: script);
    try {
      final result = await recognizer.processImage(
        mlkit.InputImage.fromFilePath(file.path),
      );
      // Printed rows, not ML Kit's blocks: a two-column receipt otherwise
      // separates every label from its value.
      return OcrText.fromPositionedLines([
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              line.text,
              left: line.boundingBox.left,
              top: line.boundingBox.top,
              right: line.boundingBox.right,
              bottom: line.boundingBox.bottom,
            ),
      ]).lines.join('\n');
    } finally {
      await recognizer.close();
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
