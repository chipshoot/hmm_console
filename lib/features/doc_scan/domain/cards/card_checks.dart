import '../document_type.dart';
import 'business_card_draft.dart';

bool _has(String? v) => v != null && v.trim().isNotEmpty;

/// A usable card has someone to name (a person or an organization) and a
/// way to reach them.
CheckResult cardCheck(BusinessCardDraft d) {
  final problems = [
    if (d.anyName == null && !_has(d.organization)) 'noNameOrOrg',
    if (d.phones.isEmpty && d.emails.isEmpty && !_has(d.website))
      'noWayToReach',
  ];
  return problems.isEmpty
      ? const CheckResult.passed()
      : CheckResult.failed(problems);
}

String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Two numbers are the same when their digits match, or one ends with the
/// other (a country code added): `+1 (416) 555-0199` = `416-555-0199`.
bool samePhone(String a, String b) {
  final x = _digits(a), y = _digits(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  final (short, long) = x.length < y.length ? (x, y) : (y, x);
  return short.length >= 7 && long.endsWith(short);
}

bool sameEmail(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

String? _pick(String? a, String? b) => _has(a) ? a : (_has(b) ? b : null);

/// Field by field, [primary] first; phones and emails are joined without
/// duplicates.
BusinessCardDraft mergeCards(
  BusinessCardDraft primary,
  BusinessCardDraft fallback,
) {
  final phones = [...primary.phones];
  for (final p in fallback.phones) {
    if (!phones.any((q) => samePhone(q.number, p.number))) phones.add(p);
  }
  final emails = [...primary.emails];
  for (final e in fallback.emails) {
    if (!emails.any((q) => sameEmail(q, e))) emails.add(e);
  }
  final raw = [
    primary.rawText,
    fallback.rawText,
  ].where((t) => _has(t)).join('\n');
  // A Chinese front and an English back: the back's name is the English
  // name.
  final han = RegExp(r'[\u3400-\u9fff]');
  final pName = primary.anyName, fName = fallback.anyName;
  final crossEnglish =
      pName != null &&
          fName != null &&
          han.hasMatch(pName) &&
          !han.hasMatch(fName)
      ? fName
      : null;
  return BusinessCardDraft(
    source: primary.source,
    fullName: _pick(primary.fullName, fallback.fullName),
    familyName: _pick(primary.familyName, fallback.familyName),
    givenName: _pick(primary.givenName, fallback.givenName),
    englishName: _pick(
      _pick(primary.englishName, fallback.englishName),
      crossEnglish,
    ),
    organization: _pick(primary.organization, fallback.organization),
    jobTitle: _pick(primary.jobTitle, fallback.jobTitle),
    department: _pick(primary.department, fallback.department),
    phones: phones,
    emails: emails,
    website: _pick(primary.website, fallback.website),
    address: _pick(primary.address, fallback.address),
    rawText: raw.isEmpty ? null : raw,
  );
}
