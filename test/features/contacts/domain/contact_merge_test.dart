import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_duplicates.dart';
import 'package:hmm_console/features/contacts/domain/contact_merge.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';

Contact _c(
  String id, {
  String? first,
  String? company,
  String? job,
  List<String> phones = const [],
  List<String> emails = const [],
  bool self = false,
  List<String>? hubs,
}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: first,
  company: company,
  jobTitle: job,
  phones: [for (final p in phones) ContactPhone(label: 'mobile', number: p)],
  emails: [for (final e in emails) ContactEmail(label: 'home', address: e)],
  isSelf: self,
  hubs: hubs,
);

void main() {
  final a = _c(
    'a',
    first: 'Amy',
    company: 'Acme',
    phones: ['416-555-0100'],
    emails: ['amy@x.com'],
    hubs: ['health'],
  );
  final b = _c(
    'b',
    first: 'Amy',
    company: 'Beta Corp',
    job: 'Nurse',
    phones: ['+14165550100', '905-555-0199'],
    emails: ['amy@work.com'],
    hubs: ['family'],
  );

  test('conflicts lists only fields both sides fill differently', () {
    expect(conflicts(a, b), [MergeField.company]);
  });

  test('equal fields stay, kept side wins conflicts by default, one-sided '
      'values are taken', () {
    final m = buildMerged(MergeDraft(kept: a, dropped: b));
    expect(m.id, 'a');
    expect(m.firstName, 'Amy');
    expect(m.company, 'Acme');
    expect(m.jobTitle, 'Nurse');
  });

  test('picking the dropped side for a conflict uses its value', () {
    final m = buildMerged(
      MergeDraft(kept: a, dropped: b, useDropped: {MergeField.company}),
    );
    expect(m.company, 'Beta Corp');
  });

  test('phones, emails and hubs are combined without duplicates', () {
    final m = buildMerged(MergeDraft(kept: a, dropped: b));
    expect(m.phones.map((p) => p.number), ['416-555-0100', '905-555-0199']);
    expect(m.emails.map((e) => e.address), ['amy@x.com', 'amy@work.com']);
    expect(m.hubs, ['health', 'family']);
  });

  test('an unticked item is left out, from either side', () {
    final m = buildMerged(
      MergeDraft(
        kept: a,
        dropped: b,
        unticked: {
          mergeItemKey(MergeItemKind.email, 'amy@work.com'),
          mergeItemKey(MergeItemKind.phone, '416 555 0100'),
        },
      ),
    );
    expect(m.emails.map((e) => e.address), ['amy@x.com']);
    expect(m.phones.map((p) => p.number), ['905-555-0199']);
  });

  test('either side "me" makes the merged contact "me"', () {
    final m = buildMerged(
      MergeDraft(
        kept: _c('a', first: 'A'),
        dropped: _c('b', self: true),
      ),
    );
    expect(m.isSelf, isTrue);
  });

  test('keeping the other side keeps its id, and choices still apply', () {
    final m = buildMerged(
      MergeDraft(kept: b, dropped: a, useDropped: {MergeField.company}),
    );
    expect(m.id, 'b');
    expect(m.company, 'Acme');
  });

  test('dismissals are combined, minus the two merged ids', () {
    final m = buildMerged(
      MergeDraft(
        kept: a.withNotDuplicateOf(['x', 'b']),
        dropped: b.withNotDuplicateOf(['y', 'a']),
      ),
    );
    expect(m.notDuplicateOf, ['x', 'y']);
    expect(m.mergedInto, isNull);
  });

  test('defaultKept prefers "me", then the fuller contact', () {
    expect(defaultKept(a, _c('m', self: true)).id, 'm');
    expect(defaultKept(a, b).id, 'b');
    expect(defaultKept(_c('p', first: 'P'), _c('q', first: 'Q')).id, 'p');
  });

  group('review fixes', () {
    test('switching Keep keeps every field pick (I1)', () {
      final d = MergeDraft(kept: a, dropped: b, useDropped: const {});
      // Company picked from A (the kept side). After swapping, A is the
      // dropped side, so the pick must become "use dropped".
      final s = d.swapped();
      expect(s.kept.id, 'b');
      expect(s.useDropped, {MergeField.company});
      expect(buildMerged(s).company, 'Acme');
      expect(s.swapped().useDropped, isEmpty);
    });

    test('pinyin and name order follow the chosen name (I2)', () {
      const k = Contact(
        id: 'k',
        contactType: ContactType.person,
        firstName: '小明',
        lastName: '王',
        phoneticFamily: 'Wang',
        phoneticGiven: 'Xiaoming',
      );
      const x = Contact(
        id: 'x',
        contactType: ContactType.person,
        firstName: '晓明',
        lastName: '汪',
        phoneticFamily: 'Wang2',
        phoneticGiven: 'Xiaoming2',
        nameOrder: ContactNameOrder.familyFirst,
      );
      final m = buildMerged(
        const MergeDraft(
          kept: k,
          dropped: x,
          useDropped: {MergeField.firstName, MergeField.lastName},
        ),
      );
      expect(m.firstName, '晓明');
      expect(m.phoneticFamily, 'Wang2');
      expect(m.phoneticGiven, 'Xiaoming2');
      expect(m.nameOrder, ContactNameOrder.familyFirst);
      // Only the dropped side has pinyin: it is kept.
      final m2 = buildMerged(
        MergeDraft(
          kept: k.copyWith(phoneticFamily: null, phoneticGiven: null),
          dropped: x.copyWith(firstName: '小明', lastName: '王'),
        ),
      );
      expect(m2.phoneticFamily, 'Wang2');
    });

    test('a person and an organization: type is a choice (I2)', () {
      const org = Contact(
        id: 'o',
        contactType: ContactType.organization,
        organizationName: 'Clinic',
      );
      expect(conflicts(a, org), contains(MergeField.contactType));
      final m = buildMerged(
        MergeDraft(kept: a, dropped: org, useDropped: {MergeField.contactType}),
      );
      expect(m.contactType, ContactType.organization);
      expect(m.displayName, 'Clinic');
    });

    test('unreadable entries of the dropped side are kept (I2)', () {
      final x = Contact(
        id: 'x',
        contactType: ContactType.person,
        firstName: 'Amy',
        unreadableEntries: const {
          'phones': [
            {'weird': 1},
          ],
        },
      );
      final m = buildMerged(MergeDraft(kept: a, dropped: x));
      expect(m.unreadableEntries['phones'], [
        {'weird': 1},
      ]);
    });

    test('defaultKept is the same on every device (I3)', () {
      final p = _c('p', first: 'Amy', self: true);
      final q = _c('q', first: 'Amy', self: true);
      expect(defaultKept(p, q).id, 'p');
      expect(defaultKept(q, p).id, 'p');
      expect(defaultKept(q, p, preferId: 'q').id, 'q');
    });

    test('hubs combine the effective hubs (a doctor stays on Health)', () {
      final doc = Contact(
        id: 'd',
        contactType: ContactType.person,
        firstName: 'Li',
        relationship: const ContactRelationship(
          category: RelationshipCategory.doctor,
        ),
      );
      final m = buildMerged(
        MergeDraft(
          kept: doc,
          dropped: _c('w', first: 'Li', hubs: ['work']),
        ),
      );
      expect(m.hubs, containsAll(['health', 'work']));
    });
  });
}
