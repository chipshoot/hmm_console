import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/features/health/data/health_card_codec.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';

const _front = VaultRef(
  path: 'notes/9/sensitive/front.jpg',
  contentType: 'image/jpeg',
  byteSize: 10,
  sensitive: true,
);

void main() {
  test('every field round-trips', () {
    final card = HealthCard(
      province: 'Ontario',
      number: '1234567890',
      versionCode: 'AB',
      issuedDate: DateTime(2024, 5, 12),
      expiryDate: DateTime(2029, 5, 12),
      frontImage: _front,
    );
    final back = HealthCardCodec.fromMap(
      HealthCardCodec.toMap(card),
      NoteAttachments(images: [_front]),
    );
    expect(back, card);
    expect(back.expiryDate, DateTime(2029, 5, 12));
  });

  test('an unknown key survives', () {
    final card = HealthCardCodec.fromMap({
      'number': '1234567890',
      'futureField': {'a': 1},
    }, NoteAttachments.empty);
    expect(HealthCardCodec.toMap(card)['futureField'], {'a': 1});
  });

  test('copyWith can clear a field', () {
    final card = HealthCard(number: '1', versionCode: 'AB');
    expect(card.copyWith(versionCode: null).versionCode, isNull);
    expect(card.copyWith(province: 'Ontario').number, '1');
  });
}
