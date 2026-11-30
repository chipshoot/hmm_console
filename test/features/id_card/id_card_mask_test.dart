import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/id_card/id_card_mask.dart';

void main() {
  test('all but the last three letters or digits are hidden', () {
    expect(maskIdNumber('1234567890'), '•••••••890');
    expect(maskIdNumber('A1234-56789-01234'), '•••••-•••••-••234');
    expect(maskIdNumber('12'), '12');
  });
}
