import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/domain/entities/contact_field.dart';
import 'business_card_draft.dart';
import 'card_checks.dart';

/// The contact after a scan, and which fields the scan filled.
class CardApplyResult {
  const CardApplyResult(this.contact, this.filled);

  final Contact contact;

  /// Field ids: name, englishName, organization, jobTitle, department,
  /// phones, emails, website, address.
  final Set<String> filled;
}

const _compoundSurnames = {
  '欧阳', '司马', '诸葛', '上官', '东方', '皇甫', '尉迟', //
  '公孙', '慕容', '令狐', '长孙', '宇文', '司徒', '夏侯',
};

final _han = RegExp(r'^[㐀-鿿]{2,4}$');
final _hasHan = RegExp(r'[㐀-鿿]');

/// A 2–4 character Chinese name split into family and given name; null for
/// anything else.
({String family, String given})? splitChineseName(String name) {
  final n = name.replaceAll(RegExp(r'\s'), '');
  if (!_han.hasMatch(n)) return null;
  final two = n.substring(0, 2);
  if (n.length >= 3 && _compoundSurnames.contains(two)) {
    return (family: two, given: n.substring(2));
  }
  return (family: n.substring(0, 1), given: n.substring(1));
}

bool _empty(String? v) => v == null || v.trim().isEmpty;
bool _has(String? v) => !_empty(v);

String _phoneLabel(CardPhoneKind k) => switch (k) {
  CardPhoneKind.mobile => 'mobile',
  CardPhoneKind.work => 'work',
  // The editor's labels are mobile/home/work/other; a fax is kept as other.
  CardPhoneKind.fax || CardPhoneKind.other => 'other',
};

/// Fills [c]'s empty fields from [d]; never replaces what is there.
///
/// [mayChangeType]: a new contact whose type the user hasn't touched becomes
/// a person when the card names someone, an organization when it doesn't.
CardApplyResult applyCardDraft(
  Contact c,
  BusinessCardDraft d, {
  required bool mayChangeType,
}) {
  final filled = <String>{};
  var next = c;

  final name = d.anyName;
  // A name already typed decides the type: a scan never hides it.
  final typedName =
      _has(c.firstName) || _has(c.lastName) || _has(c.organizationName);
  final type = mayChangeType && !typedName
      ? (name != null || _empty(d.organization)
            ? ContactType.person
            : ContactType.organization)
      : c.contactType;
  if (type != c.contactType) next = next.copyWith(contactType: type);

  if (type == ContactType.person) {
    if (name != null && _empty(c.firstName) && _empty(c.lastName)) {
      String? family = d.familyName?.trim(), given = d.givenName?.trim();
      var order = c.nameOrder;
      if (_empty(family) && _empty(given)) {
        final zh = splitChineseName(name);
        if (zh != null) {
          family = zh.family;
          given = zh.given;
        } else {
          final words = name.split(RegExp(r'\s+'));
          given = words.length > 1
              ? words.sublist(0, words.length - 1).join(' ')
              : name;
          family = words.length > 1 ? words.last : null;
        }
      }
      if (_hasHan.hasMatch('${family ?? ''}${given ?? ''}')) {
        order = ContactNameOrder.familyFirst;
      }
      next = next.copyWith(
        firstName: _has(given) ? given : null,
        lastName: _has(family) ? family : null,
        nameOrder: order,
      );
      filled.add('name');
    }
    if (_has(d.organization) && _empty(c.company)) {
      next = next.copyWith(company: d.organization!.trim());
      filled.add('organization');
    }
    if (_has(d.jobTitle) && _empty(c.jobTitle)) {
      next = next.copyWith(jobTitle: d.jobTitle!.trim());
      filled.add('jobTitle');
    }
    if (_has(d.department) && _empty(c.department)) {
      next = next.copyWith(department: d.department!.trim());
      filled.add('department');
    }
  } else if (_has(d.organization) && _empty(c.organizationName)) {
    next = next.copyWith(organizationName: d.organization!.trim());
    filled.add('organization');
  }

  if (_has(d.englishName) && _empty(c.englishName)) {
    next = next.copyWith(englishName: d.englishName!.trim());
    filled.add('englishName');
  }
  if (_has(d.website) && _empty(c.website)) {
    next = next.copyWith(website: d.website!.trim());
    filled.add('website');
  }

  final phones = [...next.phones];
  for (final p in d.phones) {
    if (p.number.trim().isEmpty) continue;
    if (phones.any((q) => samePhone(q.number, p.number))) continue;
    phones.add(
      ContactPhone(label: _phoneLabel(p.kind), number: p.number.trim()),
    );
  }
  if (phones.length != next.phones.length) {
    next = next.copyWith(phones: phones);
    filled.add('phones');
  }

  final emails = [...next.emails];
  for (final e in d.emails) {
    if (e.trim().isEmpty) continue;
    if (emails.any((q) => sameEmail(q.address, e))) continue;
    emails.add(ContactEmail(label: 'work', address: e.trim()));
  }
  if (emails.length != next.emails.length) {
    next = next.copyWith(emails: emails);
    filled.add('emails');
  }

  final address = d.address?.trim();
  if (_has(address) && !next.addresses.any((a) => a.value.trim() == address)) {
    next = next.copyWith(
      addresses: [
        ...next.addresses,
        ContactAddress(label: 'work', value: address!),
      ],
    );
    filled.add('address');
  }

  return CardApplyResult(next, filled);
}
