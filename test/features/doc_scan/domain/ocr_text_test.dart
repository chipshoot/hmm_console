import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';

void main() {
  test('normalized upper-cases, collapses spaces, drops blank lines', () {
    expect(
      OcrText.fromRaw('Costco  Wholesale\n\n  pump 4 ').normalized,
      'COSTCO WHOLESALE\nPUMP 4',
    );
  });
}
