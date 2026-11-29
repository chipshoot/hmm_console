import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/apply_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/card_checks.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';

const _new = Contact(id: 'n', contactType: ContactType.person);

BusinessCardDraft _d({
  String? fullName,
  String? familyName,
  String? givenName,
  String? englishName,
  String? organization,
  String? jobTitle,
  List<CardPhone> phones = const [],
  List<String> emails = const [],
  String? website,
  String? address,
}) => BusinessCardDraft(
  source: DraftSource.onDeviceParser,
  fullName: fullName,
  familyName: familyName,
  givenName: givenName,
  englishName: englishName,
  organization: organization,
  jobTitle: jobTitle,
  phones: phones,
  emails: emails,
  website: website,
  address: address,
);

void main() {
  test('fills only empty fields and dedupes', () {
    const c = Contact(
      id: 'a',
      contactType: ContactType.person,
      firstName: 'Ann',
      phones: [ContactPhone(label: 'work', number: '416-555-0199')],
      emails: [ContactEmail(label: 'work', address: 'a@x.com')],
    );
    final r = applyCardDraft(
      c,
      _d(
        fullName: 'Bob Lee',
        phones: const [
          CardPhone('+1 (416) 555-0199', CardPhoneKind.work),
          CardPhone('647 555 0100', CardPhoneKind.mobile),
        ],
        emails: const ['A@X.com', 'b@x.com'],
      ),
      mayChangeType: false,
    );
    expect(r.contact.firstName, 'Ann');
    expect(r.contact.lastName, isNull);
    expect(r.contact.phones.map((p) => p.number), [
      '416-555-0199',
      '647 555 0100',
    ]);
    expect(r.contact.phones.last.label, 'mobile');
    expect(r.contact.emails.map((e) => e.address), ['a@x.com', 'b@x.com']);
    expect(r.filled, containsAll(['phones', 'emails']));
    expect(r.filled.contains('name'), isFalse);
  });

  test('person card sets person, name and company', () {
    final r = applyCardDraft(
      _new,
      _d(
        fullName: 'Bob Lee',
        organization: 'Acme Inc.',
        jobTitle: 'CTO',
        website: 'acme.com',
        address: '1 King St',
      ),
      mayChangeType: true,
    );
    final c = r.contact;
    expect(c.contactType, ContactType.person);
    expect((c.firstName, c.lastName), ('Bob', 'Lee'));
    expect(c.company, 'Acme Inc.');
    expect(c.organizationName, isNull);
    expect(c.jobTitle, 'CTO');
    expect(c.website, 'acme.com');
    expect(c.addresses.single.value, '1 King St');
    expect(
      r.filled,
      containsAll(['name', 'organization', 'jobTitle', 'website', 'address']),
    );
  });

  test('no name makes an organization', () {
    final r = applyCardDraft(
      _new,
      _d(
        organization: 'Acme Plumbing Ltd.',
        phones: const [CardPhone('416 555 0000', CardPhoneKind.work)],
      ),
      mayChangeType: true,
    );
    expect(r.contact.contactType, ContactType.organization);
    expect(r.contact.organizationName, 'Acme Plumbing Ltd.');
    expect(r.contact.company, isNull);
  });

  test('existing contact keeps its type', () {
    const org = Contact(
      id: 'o',
      contactType: ContactType.organization,
      organizationName: 'Clinic',
    );
    final r = applyCardDraft(
      org,
      _d(fullName: 'Bob Lee', organization: 'Acme'),
      mayChangeType: false,
    );
    expect(r.contact.contactType, ContactType.organization);
    expect(r.contact.organizationName, 'Clinic');
  });

  test('chinese name with compound surname', () {
    final r = applyCardDraft(
      _new,
      _d(fullName: '欧阳明', englishName: 'Ming Ouyang'),
      mayChangeType: true,
    );
    final c = r.contact;
    expect((c.lastName, c.firstName), ('欧阳', '明'));
    expect(c.englishName, 'Ming Ouyang');
    expect(c.nameOrder, ContactNameOrder.familyFirst);
  });

  test('explicit family and given names win over splitting', () {
    final r = applyCardDraft(
      _new,
      _d(fullName: 'Lee Bob', familyName: 'Lee', givenName: 'Bob'),
      mayChangeType: true,
    );
    expect((r.contact.firstName, r.contact.lastName), ('Bob', 'Lee'));
  });

  test('splitChineseName', () {
    expect(splitChineseName('王小明'), (family: '王', given: '小明'));
    expect(splitChineseName('司马光'), (family: '司马', given: '光'));
    expect(splitChineseName('Bob'), isNull);
    expect(splitChineseName('王'), isNull);
    expect(splitChineseName('王小明明明'), isNull);
  });

  test('cardCheck', () {
    expect(cardCheck(_d(fullName: 'Bob', emails: ['b@x.com'])).passed, isTrue);
    expect(
      cardCheck(_d(organization: 'Acme', website: 'acme.com')).passed,
      isTrue,
    );
    expect(cardCheck(_d(fullName: 'Bob')).problems, ['noWayToReach']);
    expect(cardCheck(_d(phones: const [CardPhone('1')])).problems, [
      'noNameOrOrg',
    ]);
  });

  test('mergeCards joins two sides without duplicates', () {
    final front = _d(
      fullName: '王小明',
      phones: const [CardPhone('138 0013 8000', CardPhoneKind.mobile)],
    );
    final back = _d(
      fullName: 'Ming Wang',
      englishName: 'Ming Wang',
      phones: const [CardPhone('+86 138-0013-8000', CardPhoneKind.mobile)],
      emails: const ['wang@example.cn'],
    );
    final m = mergeCards(front, back);
    expect(m.fullName, '王小明');
    expect(m.englishName, 'Ming Wang');
    expect(m.phones.length, 1);
    expect(m.emails, ['wang@example.cn']);
  });

  test('draft isEmpty', () {
    expect(_d().isEmpty, isTrue);
    expect(_d(website: 'x.com').isEmpty, isFalse);
  });

  test('a typed name keeps the contact a person', () {
    const typed = Contact(
      id: '',
      contactType: ContactType.person,
      firstName: 'Bob',
    );
    final r = applyCardDraft(
      typed,
      _d(
        organization: 'Acme Inc.',
        phones: const [CardPhone('416 555 0000', CardPhoneKind.work)],
      ),
      mayChangeType: true,
    );
    expect(r.contact.contactType, ContactType.person);
    expect(r.contact.firstName, 'Bob');
    expect(r.contact.company, 'Acme Inc.');
  });

  test('a typed organization name keeps the contact an organization', () {
    const typed = Contact(
      id: '',
      contactType: ContactType.organization,
      organizationName: 'Clinic',
    );
    final r = applyCardDraft(
      typed,
      _d(fullName: 'Bob Lee', emails: const ['b@x.com']),
      mayChangeType: true,
    );
    expect(r.contact.contactType, ContactType.organization);
    expect(r.contact.organizationName, 'Clinic');
  });

  test('a Chinese front and an English back give the English name', () {
    final m = mergeCards(
      _d(fullName: '王小明', phones: const [CardPhone('13800138000')]),
      _d(fullName: 'Ming Wang', emails: const ['wang@example.cn']),
    );
    expect(m.fullName, '王小明');
    expect(m.englishName, 'Ming Wang');
  });
}
