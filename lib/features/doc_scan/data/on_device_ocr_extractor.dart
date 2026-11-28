import 'dart:typed_data';

import '../domain/receipts/service/receipt_draft.dart';
import '../domain/receipts/service/receipt_extractor.dart';
import 'mlkit_text_recognizer.dart';
import 'receipt_text_parser.dart';

/// Recognizes text from image bytes. Injectable so tests bypass ML Kit (which
/// needs a device/plugin). Production writes the bytes to a temp file and runs
/// the on-device recognizer.
typedef RecognizeText = Future<String> Function(Uint8List imageBytes);

/// Offline, on-device extractor. Runs ML Kit text recognition on the image,
/// then heuristics via [ReceiptTextParser]. Fills scalar fields only; does not
/// itemize. Images only — PDFs need the Cloud AI extractor.
class OnDeviceOcrExtractor implements ReceiptExtractor {
  OnDeviceOcrExtractor({RecognizeText? recognize, ReceiptTextParser? parser})
    : _recognize = recognize ?? MlKitTextRecognizer.recognizeRaw,
      _parser = parser ?? const ReceiptTextParser();

  final RecognizeText _recognize;
  final ReceiptTextParser _parser;

  @override
  Future<ReceiptDraft> extract(ReceiptInput input) async {
    if (input.isPdf) {
      throw const ReceiptExtractionException(
        'PDF receipts need Cloud AI extraction. Use a photo, or switch to '
        'Cloud AI in Settings.',
      );
    }
    try {
      final text = await _recognize(input.bytes);
      if (text.trim().isEmpty) {
        throw const ReceiptExtractionException('No text found in the image.');
      }
      return _parser.parse(text);
    } on ReceiptExtractionException {
      rethrow;
    } catch (e) {
      throw ReceiptExtractionException('Could not read the receipt: $e');
    }
  }
}
