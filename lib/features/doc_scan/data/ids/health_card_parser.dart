import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/ids/health_card_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';

// Ontario first: a 10-digit health number printed 4-3-3 (spaces or dashes),
// often followed by a 1–2 letter version code; "ISS/DÉL" and "EXP" dates.
final _number = RegExp(
  r'(?<!\d)(\d{4})\s*-?\s*(\d{3})\s*-?\s*(\d{3})(?!\s*-?\s*\d)'
  r'(?:\s*-?\s*([A-Z]{1,2})(?![A-Za-z]))?',
);
final _issuedLabel = RegExp(r'\b(ISS|D[ÉE]L|ISSUED)\b', caseSensitive: false);
final _expiryLabel = RegExp(r'\b(EXP|EXPIRY|EXPIRES)\b', caseSensitive: false);
final _birthLabel = RegExp(r'\b(DOB|DDN|BIRTH)\b', caseSensitive: false);

/// Year, month, day. The phone's text reader turns a printed dash into an
/// en or em dash, or a space, and adds stray spaces beside it.
const _ymd =
    r'(?<!\d)(\d{4})(?:\s*[-/.\u2010-\u2015]\s*|\s+)(\d{1,2})'
    r'(?:\s*[-/.\u2010-\u2015]\s*|\s+)(\d{1,2})(?!\d)';

const _provinces = <String, String>{
  'ontario': 'Ontario',
  'british columbia': 'British Columbia',
  'alberta': 'Alberta',
  'saskatchewan': 'Saskatchewan',
  'manitoba': 'Manitoba',
  'québec': 'Québec',
  'quebec': 'Québec',
  'nova scotia': 'Nova Scotia',
  'new brunswick': 'New Brunswick',
  'newfoundland': 'Newfoundland and Labrador',
  'prince edward island': 'Prince Edward Island',
};

/// Month names, English and French.
int? _month(String word) {
  final w = word.toLowerCase();
  if (w.startsWith('juin')) return 6;
  if (w.startsWith('juil')) return 7;
  if (w.length < 3) return null;
  return const {
    'jan': 1,
    'feb': 2,
    'fév': 2,
    'fev': 2,
    'mar': 3,
    'apr': 4,
    'avr': 4,
    'may': 5,
    'mai': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'aoû': 8,
    'aou': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
    'déc': 12,
  }[w.substring(0, 3)];
}

DateTime? _valid(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > DateTime(y, m + 1, 0).day) return null;
  return DateTime(y, m, d);
}

/// The first date printed in [s]: `YYYY-MM-DD` (or `/` `.`), `DD-MMM-YYYY`
/// or `MMM DD YYYY`.
DateTime? _date(String s) {
  final iso = RegExp(_ymd).firstMatch(s);
  if (iso != null) {
    return _valid(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
  }
  final dmy = RegExp(
    r'(\d{1,2})[-\s]([A-Za-zÀ-ÿ]{3,})\.?[-\s,]+(\d{4})',
  ).firstMatch(s);
  if (dmy != null) {
    final m = _month(dmy[2]!);
    if (m != null) return _valid(int.parse(dmy[3]!), m, int.parse(dmy[1]!));
  }
  final mdy = RegExp(
    r'([A-Za-zÀ-ÿ]{3,})\.?\s+(\d{1,2}),?\s+(\d{4})',
  ).firstMatch(s);
  if (mdy != null) {
    final m = _month(mdy[1]!);
    if (m != null) return _valid(int.parse(mdy[3]!), m, int.parse(mdy[2]!));
  }
  return null;
}

/// Every date printed in [s], left to right.
List<DateTime> _allDates(String s) {
  final out = <DateTime>[];
  var rest = s;
  while (true) {
    final starts =
        [
            RegExp(_ymd),
            RegExp(r'\d{1,2}[-\s][A-Za-zÀ-ÿ]{3,}\.?[-\s,]+\d{4}'),
            RegExp(r'[A-Za-zÀ-ÿ]{3,}\.?\s+\d{1,2},?\s+\d{4}'),
          ].map((r) => r.firstMatch(rest)).whereType<RegExpMatch>().toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    if (starts.isEmpty) return out;
    final m = starts.first;
    final d = _date(m[0]!);
    if (d != null) out.add(d);
    rest = rest.substring(m.end);
  }
}

/// Issued and expiry dates by their labels. Each label takes the first date
/// printed after it on its own line (so a birth date or the other label's
/// date earlier on the line is never picked up). A label line with no dates
/// takes the dates on the next line, in the labels' order.
(DateTime?, DateTime?) _labelledDates(List<String> lines) {
  DateTime? issued, expiry;
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    final iss = _issuedLabel.firstMatch(l);
    final exp = _expiryLabel.firstMatch(l);
    final dob = _birthLabel.firstMatch(l);
    if (iss == null && exp == null) continue;
    DateTime? after(RegExpMatch m) {
      final ds = _allDates(l.substring(m.end));
      return ds.isEmpty ? null : ds.first;
    }

    if (_allDates(l).isEmpty && i + 1 < lines.length) {
      final next = _allDates(lines[i + 1]);
      // A birth label in the row takes its own date, so the others line up.
      final labels = [
        if (iss != null) (iss.start, 'iss'),
        if (exp != null) (exp.start, 'exp'),
        if (dob != null) (dob.start, 'dob'),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      for (var k = 0; k < labels.length && k < next.length; k++) {
        if (labels[k].$2 == 'iss') issued ??= next[k];
        if (labels[k].$2 == 'exp') expiry ??= next[k];
      }
      continue;
    }
    if (iss != null) issued ??= after(iss);
    if (exp != null) expiry ??= after(exp);
  }
  return (issued, expiry);
}

/// Reads a health card from the phone's recognised text; null when nothing
/// card-like was found.
HealthCardDraft? parseHealthCardText(List<String> rawLines) {
  final lines = [
    for (final l in rawLines)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (lines.isEmpty) return null;
  final text = lines.join('\n');

  String? number, version;
  for (final l in lines) {
    final m = _number.firstMatch(l);
    if (m == null) continue;
    number = '${m[1]}${m[2]}${m[3]}';
    version = m[4];
    break;
  }

  var (issued, expiry) = _labelledDates(lines);
  // The text reader often returns labels and dates as separate blocks in a
  // different order. A card prints birth < issue < expiry, so fall back to
  // order in time: the latest is the expiry, and the issue date is the
  // latest one before it within 10 years (a birth date is further back).
  if (issued == null || expiry == null) {
    final all = _allDates(text).toSet().toList()..sort();
    if (all.length >= 2) {
      expiry ??= all.last;
      final exp = expiry;
      final before = all.where(
        (d) =>
            d.isBefore(exp) &&
            d.isAfter(DateTime(exp.year - 10, exp.month, exp.day)),
      );
      if (before.isNotEmpty) issued ??= before.last;
    }
  }

  String? province;
  final lower = text.toLowerCase();
  for (final e in _provinces.entries) {
    if (lower.contains(e.key)) {
      province = e.value;
      break;
    }
  }

  final draft = HealthCardDraft(
    number: number,
    versionCode: version,
    issuedDate: issued,
    expiryDate: expiry,
    province: province,
    rawText: text,
  );
  return draft.isEmpty ? null : draft;
}

/// Reads a health card from the phone's recognised text. Never AI.
class HealthCardParserReader implements DocReader<HealthCardDraft> {
  const HealthCardParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<HealthCardDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseHealthCardText(text.lines);
  }
}
