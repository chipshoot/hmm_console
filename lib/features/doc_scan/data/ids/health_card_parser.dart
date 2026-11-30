import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/ids/health_card_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';

// Ontario first: a 10-digit health number printed 4-3-3 (spaces or dashes),
// often followed by a 1–2 letter version code; "ISS/DÉL" and "EXP" dates.
final _number = RegExp(
  r'(?<![\d])(\d{4})[\s-]?(\d{3})[\s-]?(\d{3})(?![\s-]?\d)'
  r'(?:[\s-]+([A-Z]{1,2}))?(?![A-Za-z])',
);
final _issuedLabel = RegExp(r'\b(ISS|D[ÉE]L|ISSUED)\b', caseSensitive: false);
final _expiryLabel = RegExp(r'\b(EXP|EXPIRY|EXPIRES)\b', caseSensitive: false);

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
  final iso = RegExp(r'(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})').firstMatch(s);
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

  DateTime? issued, expiry;
  for (final l in lines) {
    if (issued == null && _issuedLabel.hasMatch(l)) issued = _date(l);
    if (expiry == null && _expiryLabel.hasMatch(l)) expiry = _date(l);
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
