import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mlkit_text_recognizer.dart';
import '../domain/ocr_text.dart';
import '../domain/receipts/service/service_receipt_type.dart';
import '../domain/scan_pipeline.dart';
import 'receipt_extractor_providers.dart';

final textRecognizerProvider = Provider<TextRecognizer>(
  (_) => MlKitTextRecognizer(),
);

final scanPipelineProvider = Provider<ScanPipeline>(
  (ref) => DefaultScanPipeline(
    recognizer: ref.watch(textRecognizerProvider),
    mode: () => ref.read(receiptExtractorModeProvider),
  ),
);

final serviceReceiptTypeProvider = Provider<ServiceReceiptType>(
  (ref) => ServiceReceiptType(
    ref.watch(receiptExtractorProvider),
    ref.watch(receiptExtractorModeProvider),
  ),
);
