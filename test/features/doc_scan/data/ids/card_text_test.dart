import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/ids/card_text.dart';

void main() {
  test('slash dates beside Ontario licence labels', () {
    final d = labelledCardDates(['4a ISS/DÉL 2020/01/15', '4b EXP 2025/03/12']);
    expect(d.issued, DateTime(2020, 1, 15));
    expect(d.expiry, DateTime(2025, 3, 12));
  });

  test('slash dates below labels with a birth label in the row', () {
    final d = labelledCardDates([
      '3 DOB/DDN  4a ISS/DÉL  4b EXP',
      '1980/01/02  2020/01/15  2025/03/12',
    ]);
    expect(d.issued, DateTime(2020, 1, 15));
    expect(d.expiry, DateTime(2025, 3, 12));
  });

  test('by order fills only what is missing', () {
    final d = cardDatesByOrder(
      '1980/01/02 2020/01/15 2025/03/12',
      issued: DateTime(2019, 1, 1),
    );
    expect(d.issued, DateTime(2019, 1, 1));
    expect(d.expiry, DateTime(2025, 3, 12));
  });

  test('province by name', () {
    expect(cardProvince("ONTARIO DRIVER'S LICENCE"), 'Ontario');
    expect(cardProvince('nothing'), isNull);
  });

  test('a 4-3-3 health number is not a date', () {
    expect(allCardDates('1234 567 890'), isEmpty);
  });
}
