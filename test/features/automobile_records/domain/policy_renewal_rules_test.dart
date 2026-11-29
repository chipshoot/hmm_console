import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/contact_block/contact_info.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/auto_insurance_policy.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/coverage_item.dart';
import 'package:hmm_console/features/automobile_records/domain/policy_renewal_rules.dart';

AutoInsurancePolicy pol({
  int id = 1,
  String? uuid,
  String? from,
  DateTime? effective,
  DateTime? expiry,
  bool isActive = true,
  String number = 'P-1',
}) => AutoInsurancePolicy(
  id: id,
  automobileId: 7,
  provider: 'Maple Mutual',
  policyNumber: number,
  effectiveDate: effective ?? DateTime(2026, 1, 15).toUtc(),
  expiryDate: expiry ?? DateTime(2027, 1, 15).toUtc(),
  premium: 1200,
  currency: 'CAD',
  deductible: 500,
  coverage: const [
    CoverageItem(type: 'Liability', limit: 2000000, deductible: 0),
  ],
  notes: 'old notes',
  isActive: isActive,
  contacts: const [ContactInfo(name: 'Agent')],
  noteUuid: uuid,
  renewal: from == null ? null : PolicyRenewal(fromUuid: from),
);

void expectDay(DateTime actual, int y, int m, int d) {
  final l = actual.toLocal();
  expect([l.year, l.month, l.day], [y, m, d]);
}

void main() {
  group('renewedExpiry', () {
    test('a year term renews for a year', () {
      expectDay(
        renewedExpiry(DateTime(2026, 1, 15), DateTime(2027, 1, 15)),
        2028,
        1,
        15,
      );
    });
    test('six months ending on the 31st stays on the 31st', () {
      expectDay(
        renewedExpiry(DateTime(2026, 1, 31), DateTime(2026, 7, 31)),
        2027,
        1,
        31,
      );
    });
    test('Aug 31 to Feb 28 is not whole months, so it renews by days', () {
      expectDay(
        renewedExpiry(DateTime(2025, 8, 31), DateTime(2026, 2, 28)),
        2026,
        8,
        28,
      );
    });
    test('an uneven term renews by days', () {
      expectDay(
        renewedExpiry(DateTime(2026, 3, 1), DateTime(2026, 8, 29)),
        2027,
        2,
        26,
      );
    });
    test('stored as UTC', () {
      expect(
        renewedExpiry(DateTime(2026, 1, 15), DateTime(2027, 1, 15)).isUtc,
        isTrue,
      );
    });
  });

  test('renewalDraft copies the policy into the next term', () {
    final old = pol(uuid: 'u-a');
    final d = renewalDraft(old, renewal: const PolicyRenewal(fromUuid: 'u-a'));
    expect(d.id, 0);
    expect(d.provider, 'Maple Mutual');
    expect(d.policyNumber, 'P-1');
    expect(d.premium, 1200);
    expect(d.currency, 'CAD');
    expect(d.deductible, 500);
    expect(d.coverage.single.type, 'Liability');
    expect(d.contacts.single.name, 'Agent');
    expect(d.notes, isNull);
    expect(d.attachments.isEmpty, isTrue);
    expect(d.isActive, isTrue);
    expect(d.effectiveDate, old.expiryDate);
    expectDay(d.expiryDate, 2028, 1, 15);
    expect(d.renewal!.fromUuid, 'u-a');
  });

  group('canRenew', () {
    final now = DateTime(2027, 6, 1, 10);
    test('false once renewed', () {
      final p = pol(uuid: 'u-a', expiry: DateTime(2027, 7, 1).toUtc());
      expect(canRenew(p, {'u-a'}, now), isFalse);
    });
    test('false 91 days after expiry, true at 89', () {
      final late = pol(uuid: 'u-a', expiry: DateTime(2027, 3, 2).toUtc());
      final inTime = pol(uuid: 'u-b', expiry: DateTime(2027, 3, 4).toUtc());
      expect(canRenew(late, {}, now), isFalse);
      expect(canRenew(inTime, {}, now), isTrue);
    });
    test('a policy switched off by hand can still be renewed', () {
      final p = pol(
        uuid: 'u-a',
        expiry: DateTime(2027, 7, 1).toUtc(),
        isActive: false,
      );
      expect(canRenew(p, {}, now), isTrue);
    });
    test('without a uuid only the date counts', () {
      final p = pol(expiry: DateTime(2027, 7, 1).toUtc());
      expect(canRenew(p, {'u-a'}, now), isTrue);
    });
  });

  test('renewedUuids lists every renewed term', () {
    expect(renewedUuids([pol(uuid: 'b', from: 'a'), pol(uuid: 'a')]), {'a'});
  });

  group('groupTerms', () {
    test('chains newest first, unlinked policies alone', () {
      final a = pol(id: 1, uuid: 'a', effective: DateTime.utc(2024, 1, 1));
      final b = pol(
        id: 2,
        uuid: 'b',
        from: 'a',
        effective: DateTime.utc(2025, 1, 1),
      );
      final c = pol(
        id: 3,
        uuid: 'c',
        from: 'b',
        effective: DateTime.utc(2026, 1, 1),
      );
      final d = pol(id: 4, uuid: 'd', effective: DateTime.utc(2025, 6, 1));
      final terms = groupTerms([a, d, b, c]);
      expect(terms.map((t) => t.current.id), [3, 4]);
      expect(terms.first.previous.map((p) => p.id), [2, 1]);
      expect(terms.last.previous, isEmpty);
    });
    test('a cycle does not loop', () {
      final a = pol(id: 1, uuid: 'a', from: 'b');
      final b = pol(id: 2, uuid: 'b', from: 'a');
      final terms = groupTerms([a, b]);
      final all = [
        for (final t in terms) ...[t.current, ...t.previous],
      ];
      expect(all.map((p) => p.id).toSet(), {1, 2});
      expect(all, hasLength(2));
    });
  });

  group('carInsuranceUpdate', () {
    final old = pol(number: 'P-1', expiry: DateTime(2027, 1, 15).toUtc());
    final next = pol(number: 'P-2', expiry: DateTime(2028, 1, 15).toUtc());
    test('car values equal to the old policy follow the renewal', () {
      final u = carInsuranceUpdate(
        carNumber: 'P-1',
        carExpiry: DateTime(2027, 1, 15),
        old: old,
        next: next,
      )!;
      expect(u.policyNumber, 'P-2');
      expectDay(u.expiry!, 2028, 1, 15);
    });
    test('empty car values are filled', () {
      final u = carInsuranceUpdate(
        carNumber: '',
        carExpiry: null,
        old: old,
        next: next,
      )!;
      expect(u.policyNumber, 'P-2');
      expect(u.expiry, isNotNull);
    });
    test('a different car number is left alone', () {
      final u = carInsuranceUpdate(
        carNumber: 'OTHER',
        carExpiry: DateTime(2027, 1, 15),
        old: old,
        next: next,
      )!;
      expect(u.policyNumber, isNull);
      expect(u.expiry, isNotNull);
    });
    test('nothing to change gives null', () {
      expect(
        carInsuranceUpdate(
          carNumber: 'OTHER',
          carExpiry: DateTime(2020, 1, 1),
          old: old,
          next: next,
        ),
        isNull,
      );
    });
  });
}
