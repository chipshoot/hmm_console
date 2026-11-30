import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/health_card_type.dart';
import 'package:hmm_console/features/health/domain/apply_health_card_scan.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';

final _old = HealthCard(
  province: 'Ontario',
  number: '1234567890',
  versionCode: 'AB',
  issuedDate: DateTime(2019, 5, 12),
  expiryDate: DateTime(2024, 5, 12),
);

void main() {
  test('adding: only empty fields are filled', () {
    final r = applyHealthCardScan(
      current: const HealthCard(number: '1111111111'),
      draft: HealthCardDraft(
        number: '1234567890',
        versionCode: 'AB',
        expiryDate: DateTime(2029, 5, 12),
      ),
      renew: false,
    );
    expect(r.card.number, '1111111111');
    expect(r.card.versionCode, 'AB');
    expect(r.card.expiryDate, DateTime(2029, 5, 12));
    expect(r.filled, 2);
    expect(r.notRead, isEmpty);
  });

  test('renewing: read values replace the old card', () {
    final r = applyHealthCardScan(
      current: _old,
      draft: HealthCardDraft(
        number: '1234567890',
        versionCode: 'CD',
        issuedDate: DateTime(2024, 5, 1),
        expiryDate: DateTime(2029, 5, 12),
      ),
      renew: true,
    );
    expect(r.card.versionCode, 'CD');
    expect(r.card.issuedDate, DateTime(2024, 5, 1));
    expect(r.card.expiryDate, DateTime(2029, 5, 12));
    expect(r.notRead, isEmpty);
  });

  test('renewing without a read expiry keeps the old one, marked', () {
    final r = applyHealthCardScan(
      current: _old,
      draft: const HealthCardDraft(number: '1234567890', versionCode: 'CD'),
      renew: true,
    );
    expect(r.card.expiryDate, DateTime(2024, 5, 12));
    expect(r.notRead, {'issuedDate', 'expiryDate'});
  });

  test('a scan that read nothing changes nothing', () {
    final r = applyHealthCardScan(
      current: _old,
      draft: const HealthCardDraft(),
      renew: true,
    );
    expect(r.filled, 0);
    expect(r.card, _old);
    expect(r.notRead, {'number', 'versionCode', 'issuedDate', 'expiryDate'});
  });
}
