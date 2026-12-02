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
}
