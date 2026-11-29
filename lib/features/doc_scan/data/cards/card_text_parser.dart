import '../../domain/cards/business_card_draft.dart';
import '../../domain/doc_ai_policy.dart';

final _email = RegExp(r'[\w.+\-]+@[\w\-]+(\.[\w\-]+)+');
final _website = RegExp(
  r'(https?://\S+|www\.[\w\-]+(\.[\w\-]+)+\S*|\b[\w\-]+\.(com|cn|ca|net|org|io|co|hk|tw|us|uk)(/\S*)?\b)',
  caseSensitive: false,
);
final _labelPrefix = RegExp(
  r'^(邮箱|电邮|E-?mail|Email|E|网址|网站|Web|Website|W|地址|Address|Addr|Add|A)\s*[:：]\s*',
  caseSensitive: false,
);
final _addressPrefix = RegExp(
  r'^(地址|Address|Addr|Add|A)\s*[:：]\s*',
  caseSensitive: false,
);

/// A phone marker (optional) and a number with at least 7 digits.
final _phone = RegExp(
  r'(?:(手机|移动电话|电话|座机|传真|总机|(?<![A-Za-z])(?:mobile|mob|cell|tel|phone|office|fax|m|t|f|p|o)(?![A-Za-z]))\s*[:：.]?\s*)?(\+?\(?\d[\d\s().\-]{5,}\d)',
  caseSensitive: false,
);

final _company = RegExp(
  r'(有限公司|股份公司|公司|集团|事务所|研究院|研究所|银行|工作室|(?<![A-Za-z])(Inc|Ltd|LLC|LLP|Corp|Corporation|Co|Company|Limited|GmbH|Group|Holdings|Technologies|Solutions|Associates)(?![A-Za-z]))',
  caseSensitive: false,
);
final _title = RegExp(
  r'(总经理|副总裁|总裁|董事长|董事|总监|经理|主任|主管|工程师|顾问|助理|专员|设计师|律师|会计师|医生|教授|主席|秘书|代表|创始人|合伙人|(?<![A-Za-z])(Manager|Director|Engineer|CEO|CTO|CFO|COO|CIO|President|VP|Vice|Consultant|Officer|Specialist|Analyst|Designer|Developer|Partner|Founder|Lead|Head|Coordinator|Representative|Agent|Advisor|Adviser|Architect|Supervisor|Assistant|Lawyer|Accountant|Broker|Realtor|Executive|Associate)(?![A-Za-z]))',
  caseSensitive: false,
);
final _department = RegExp(
  r'((?<![A-Za-z])(Dept|Department|Division)(?![A-Za-z])|^[㐀-鿿]{1,8}(部|中心|处|科)$)',
  caseSensitive: false,
);
final _zhAddress = RegExp(r'(省|市|区|县|路|街|道|号|大厦|楼|室)');
final _enStreet = RegExp(
  r'^\d+[A-Za-z]?\s+.*(?<![A-Za-z])(St|Street|Ave|Avenue|Rd|Road|Blvd|Boulevard|Dr|Drive|Way|Lane|Ln|Ct|Court|Cres|Crescent|Pkwy|Parkway|Hwy|Highway|Pl|Place|Sq|Square|Suite|Unit)(?![A-Za-z])',
  caseSensitive: false,
);
final _postal = RegExp(
  r'([A-Z]\d[A-Z]\s?\d[A-Z]\d|\b[A-Z]{2}\s+\d{5}(-\d{4})?\b)',
);

final _hanName = RegExp(r'^[㐀-鿿]{2,4}$');
final _latinName = RegExp(r"^[A-Z][A-Za-z'\-.]*(\s+[A-Z][A-Za-z'\-.]*){1,2}$");
const _latinPart = r"[A-Z][A-Za-z'\-.]*(?:\s+[A-Z][A-Za-z'\-.]*){0,2}";
const _sep = r'\s*[\s/|·,，]\s*';
final _mixedName = RegExp('^([㐀-鿿]{2,4})$_sep($_latinPart)\$');
final _mixedNameLatinFirst = RegExp('^($_latinPart)$_sep([㐀-鿿]{2,4})\$');
final _leftoverNoise = RegExp(
  r'(邮箱|电邮|E-?mail|Email|网址|网站|Website|Web|电话|手机|传真|Tel|Phone|Mobile|Cell|Fax|[\s:：|/,;·•\-])',
  caseSensitive: false,
);

/// Nothing but labels and punctuation left on a line.
bool _spent(String s) => s.replaceAll(_leftoverNoise, '').isEmpty;

int _digitCount(String s) => s.replaceAll(RegExp(r'\D'), '').length;

CardPhoneKind _kind(String? marker) {
  final m = (marker ?? '').toLowerCase();
  if (const ['手机', '移动电话', 'mobile', 'mob', 'cell', 'm'].contains(m)) {
    return CardPhoneKind.mobile;
  }
  if (const ['传真', 'fax', 'f'].contains(m)) return CardPhoneKind.fax;
  if (m.isEmpty) return CardPhoneKind.other;
  return CardPhoneKind.work;
}

/// Reads a business card's recognised lines with rules (English and
/// Chinese). Null when nothing usable was found.
BusinessCardDraft? parseCardText(List<String> input) {
  final lines = [
    for (final l in input)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  String? fullName, englishName, organization, jobTitle, department;
  String? website, address;
  final phones = <CardPhone>[];
  final emails = <String>[];
  final rest = <String>[];

  for (final original in lines) {
    var line = original;
    // Emails, then numbers, are taken out of the line; what remains (a
    // website, say) is still read.
    final emailMatches = _email.allMatches(line).map((m) => m.group(0)!);
    if (emailMatches.isNotEmpty) {
      emails.addAll(emailMatches.where((e) => !emails.contains(e)));
      line = line.replaceAll(_email, ' ').trim();
      if (_spent(line)) continue;
    }
    final addr = _addressPrefix.firstMatch(line);
    if (addr != null) {
      address ??= line.substring(addr.end).trim();
      continue;
    }
    final phoneMatches = [
      for (final m in _phone.allMatches(line))
        if (_digitCount(m.group(2)!) >= 7) m,
    ];
    final digitsOnly = line.replaceAll(_phone, '').trim();
    if (phoneMatches.isNotEmpty &&
        (phoneMatches.any((m) => m.group(1) != null) ||
            digitsOnly.length <= 3)) {
      for (final m in phoneMatches) {
        phones.add(CardPhone(m.group(2)!.trim(), _kind(m.group(1))));
      }
      line = line.replaceAll(_phone, ' ').trim();
      if (_spent(line)) continue;
    }
    final body = line.replaceFirst(_labelPrefix, '').trim();
    final site = _website.firstMatch(body);
    if (site != null && site.group(0)!.length >= body.length - 2) {
      website ??= site.group(0);
      continue;
    }
    if (_company.hasMatch(line)) {
      organization ??= line;
      continue;
    }
    if (_enStreet.hasMatch(line) ||
        (_postal.hasMatch(line) && line.contains(',')) ||
        (_zhAddress.hasMatch(line) &&
            line.length >= 6 &&
            RegExp(r'[㐀-鿿]').hasMatch(line))) {
      address ??= line;
      continue;
    }
    if (_department.hasMatch(line)) {
      department ??= line;
      continue;
    }
    if (_title.hasMatch(line)) {
      jobTitle ??= line;
      continue;
    }
    rest.add(line);
  }

  // A Chinese name is the name and a Latin one its English name, whichever
  // is printed first; on a Latin-only card the first Latin name is the name.
  String? hanName, latinName;
  for (final line in rest) {
    final mixed = _mixedName.firstMatch(line);
    final latinFirst = _mixedNameLatinFirst.firstMatch(line);
    if (mixed != null) {
      hanName ??= mixed.group(1);
      latinName ??= mixed.group(2);
    } else if (latinFirst != null) {
      latinName ??= latinFirst.group(1);
      hanName ??= latinFirst.group(2);
    } else if (_hanName.hasMatch(line)) {
      hanName ??= line;
    } else if (_latinName.hasMatch(line)) {
      latinName ??= line;
    }
  }
  if (hanName != null) {
    fullName = hanName;
    englishName = latinName;
  } else {
    fullName = latinName;
  }

  final draft = BusinessCardDraft(
    source: DraftSource.onDeviceParser,
    fullName: fullName,
    englishName: englishName,
    organization: organization,
    jobTitle: jobTitle,
    department: department,
    phones: phones,
    emails: emails,
    website: website,
    address: address,
    rawText: lines.isEmpty ? null : lines.join('\n'),
  );
  return draft.isEmpty ? null : draft;
}
