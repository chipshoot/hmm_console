import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/fuel/general_fuel_parser_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';

/// A recognised line [h] high whose top is at [y], from x [l] to [r].
OcrLine _at(
  String text,
  double y, {
  double l = 0,
  double r = 100,
  double h = 20,
}) => OcrLine(text, left: l, top: y, right: r, bottom: y + h);

/// Costco's layout as ML Kit returns it: the label column as one block,
/// then the value column as another.
final _costcoBlocks = [
  _at('Costco 1169', 0, l: 60, r: 220),
  _at('Pump #', 100),
  _at('Grade:', 125),
  _at('Litres:', 150),
  _at('Price/Litre:', 175),
  _at('Fuel Sale:', 200),
  _at('23', 101, l: 200, r: 240),
  _at('Unleaded', 126, l: 200, r: 300),
  _at('38.985', 151, l: 200, r: 280),
  _at(r'$1.399', 176, l: 200, r: 280),
  _at(r'$54.54', 201, l: 200, r: 280),
  _at('2026/11/16 18:04:59', 300, r: 250),
  _at('Invoice: 0010019480', 325, r: 250),
];

void main() {
  test('a label and its value in another column share one row', () {
    final t = OcrText.fromPositionedLines(_costcoBlocks);
    expect(t.lines, [
      'Costco 1169',
      'Pump # 23',
      'Grade: Unleaded',
      'Litres: 38.985',
      r'Price/Litre: $1.399',
      r'Fuel Sale: $54.54',
      '2026/11/16 18:04:59',
      'Invoice: 0010019480',
    ]);
  });

  test('a slightly tilted photo still pairs label and value', () {
    final t = OcrText.fromPositionedLines([
      _at('Litres:', 100),
      _at('Price/Litre:', 125),
      _at('38.985', 106, l: 200, r: 280),
      _at(r'$1.399', 131, l: 200, r: 280),
    ]);
    expect(t.lines, ['Litres: 38.985', r'Price/Litre: $1.399']);
  });

  test('values on the next printed line stay on their own row', () {
    final t = OcrText.fromPositionedLines([
      _at('TOTAL', 100),
      _at('54.54', 122, l: 200, r: 280),
    ]);
    expect(t.lines, ['TOTAL', '54.54']);
  });

  test('blank lines are dropped and an empty page has no lines', () {
    expect(OcrText.fromPositionedLines([_at('  ', 0)]).lines, isEmpty);
    expect(OcrText.fromPositionedLines(const []).lines, isEmpty);
  });

  test('the general parser reads a two-column receipt from rows', () async {
    final draft = await GeneralFuelParserReader().read(
      ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg'),
      ReadContext.memoised(
        mode: ReceiptExtractorMode.onDevice,
        ocr: () async => OcrText.fromPositionedLines(_costcoBlocks),
      ),
    );
    expect(draft, isNotNull);
    expect(draft!.volume, 38.985);
    expect(draft.unitPrice, 1.399);
    expect(draft.subtotal, 54.54);
    expect(draft.date, DateTime(2026, 11, 16, 18, 4));
    expect(draft.receiptNumber, '0010019480');
  });
}
