import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/presentation/dev/sheet_readout.dart';

void main() {
  test('masks letters and digits but keeps label words', () {
    expect(maskSheetLine('Location: 12 Oak St'), 'Location: 99 Aaa St');
    expect(maskSheetLine('JOHN SMITH'), 'AAAA AAAAA');
    expect(
      maskSheetLine('Appointment Date: 2026-12-10'),
      'Appointment Date: 9999-99-99',
    );
    expect(maskSheetLine('Dr. Wong'), 'Dr. Aaaa');
  });

  test('tags patient lines and the line used as the place', () {
    final rows = sheetReadoutRows([
      'JANE DOE',
      '12 Oak St',
      'Toronto ON M4C 1B2',
      'Clinic: X',
    ], address: null);
    expect(rows[0], startsWith('[P]'));
    expect(rows[1], startsWith('[P]'));
    expect(rows[3], startsWith('[ ]'));
    final picked = sheetReadoutRows(['1 Main St'], address: '1 Main St');
    expect(picked.single, startsWith('[A]'));
  });
}
