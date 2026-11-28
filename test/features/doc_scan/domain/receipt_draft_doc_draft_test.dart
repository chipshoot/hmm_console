import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/line_item_type.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

void main() {
  test('draftSource follows the extractor mode', () {
    expect(
      const ReceiptDraft(source: ReceiptExtractorMode.onDevice).draftSource,
      DraftSource.onDeviceParser,
    );
    expect(
      const ReceiptDraft(source: ReceiptExtractorMode.provider).draftSource,
      DraftSource.provider,
    );
    expect(
      const ReceiptDraft(source: ReceiptExtractorMode.cloudAi).draftSource,
      DraftSource.cloudAi,
    );
  });

  test('isEmpty only when nothing was found', () {
    expect(
      const ReceiptDraft(source: ReceiptExtractorMode.onDevice).isEmpty,
      isTrue,
    );
    expect(
      const ReceiptDraft(
        source: ReceiptExtractorMode.onDevice,
        shopName: 'A',
      ).isEmpty,
      isFalse,
    );
    expect(
      const ReceiptDraft(
        source: ReceiptExtractorMode.onDevice,
        lineItems: [ReceiptLineItem(type: LineItemType.part, name: 'x')],
      ).isEmpty,
      isFalse,
    );
  });

  test('ScanInput.isPdf and the ReceiptInput typedef', () {
    final ReceiptInput i = ScanInput(
      bytes: Uint8List(0),
      contentType: 'application/pdf',
    );
    expect(i.isPdf, isTrue);
    expect(i.sensitive, isFalse);
  });
}
