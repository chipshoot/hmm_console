import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/driver_licence_type.dart';
import 'package:hmm_console/features/driver_licence/domain/apply_licence_scan.dart';
import 'package:hmm_console/features/driver_licence/domain/driver_licence.dart';

void main() {
  test('copyWith: null clears, omitted keeps, extraFields always kept', () {
    final l = DriverLicence(
      number: 'A1234-56789-01234',
      licenceClass: 'G',
      extraFields: const {'k': 1},
    );
    final c = l.copyWith(number: null);
    expect(c.number, isNull);
    expect(c.licenceClass, 'G');
    expect(c.extraFields, {'k': 1});
  });

  test('adding fills only empty fields', () {
    final r = applyLicenceScan(
      current: const DriverLicence(licenceClass: 'G'),
      draft: LicenceDraft(
        number: 'A1234-56789-01234',
        licenceClass: 'G2',
        expiryDate: DateTime(2030, 1, 2),
      ),
      renew: false,
    );
    expect(r.licence.licenceClass, 'G');
    expect(r.licence.number, 'A1234-56789-01234');
    expect(r.licence.expiryDate, DateTime(2030, 1, 2));
    expect(r.filled, 2);
    expect(r.notRead, isEmpty);
  });

  test('renewing replaces; an unread expiry is kept and marked', () {
    final r = applyLicenceScan(
      current: DriverLicence(
        licenceClass: 'G2',
        issuedDate: DateTime(2020, 1, 1),
        expiryDate: DateTime(2025, 1, 1),
      ),
      draft: LicenceDraft(licenceClass: 'G', issuedDate: DateTime(2025, 1, 2)),
      renew: true,
    );
    expect(r.licence.licenceClass, 'G');
    expect(r.licence.issuedDate, DateTime(2025, 1, 2));
    expect(r.licence.expiryDate, DateTime(2025, 1, 1));
    expect(r.notRead, containsAll(['expiryDate', 'number']));
  });

  test('renewing: the same number typed differently is left alone', () {
    final r = applyLicenceScan(
      current: const DriverLicence(number: 'a1234 56789 01234'),
      draft: const LicenceDraft(number: 'A1234-56789-01234'),
      renew: true,
    );
    expect(r.licence.number, 'a1234 56789 01234');
    expect(r.filled, 0);
  });

  test('province only when empty, in both modes', () {
    for (final renew in [false, true]) {
      final kept = applyLicenceScan(
        current: const DriverLicence(jurisdiction: 'Quebec'),
        draft: const LicenceDraft(jurisdiction: 'Ontario'),
        renew: renew,
      );
      expect(kept.licence.jurisdiction, 'Quebec');
      final filled = applyLicenceScan(
        current: const DriverLicence(),
        draft: const LicenceDraft(jurisdiction: 'Ontario'),
        renew: renew,
      );
      expect(filled.licence.jurisdiction, 'Ontario');
    }
  });
}
