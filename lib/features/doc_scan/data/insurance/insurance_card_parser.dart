import '../../domain/doc_ai_policy.dart';
import '../../domain/insurance/insurance_card_draft.dart';

// Label-led rules for a pink slip. Canadian cards are often bilingual, so
// every label has its English and French forms.
final _policyLabel = RegExp(
  r"n[°ºo]\.?\s*de\s*police|policy\s*(?:no\.?|number|num\.?|#)",
  caseSensitive: false,
);
final _effectiveLabel = RegExp(
  r"date\s*d['’]\s*effet|effective(?:\s*date)?",
  caseSensitive: false,
);
final _expiryLabel = RegExp(
  r"date\s*d['’]\s*expiration|expiry(?:\s*date)?|expiration(?:\s*date)?",
  caseSensitive: false,
);
final _insurerLabel = RegExp(
  r"compagnie\s*d['’]\s*assurance|assureur|insurance\s*company|insurer",
  caseSensitive: false,
);
final _insuredLabel = RegExp(
  r"named\s*insured|assur[ée]\s*d[ée]sign[ée]",
  caseSensitive: false,
);
final _labels = [
  _policyLabel,
  _effectiveLabel,
  _expiryLabel,
  _insurerLabel,
  _insuredLabel,
];

/// French labels on the card: numeric dates are then read day-first when
/// both readings make sense.
final _frenchLabel = RegExp(
  r"date\s*d['’]\s*effet|date\s*d['’]\s*expiration|n[°ºo]\.?\s*de\s*police"
  r"|assureur",
  caseSensitive: false,
);

final _vin = RegExp(r'(?<![A-Z0-9])[A-HJ-NPR-Z0-9]{17}(?![A-Z0-9])');
final _vehicle = RegExp(
  r'^(198\d|199\d|20[0-2]\d|203[0-5])\s+([A-Za-z][\w-]*)\s+(.+)$',
);

String _strip(String s) =>
    s.replaceAll(RegExp(r'^[\s:/.\-#|]+|[\s:/.\-#|]+$'), '');

bool _isLabelLine(String line) => _labels.any((r) => r.hasMatch(line));

/// The value printed with [label]: the rest of its line once every label is
/// removed, or the next line when the label stands alone.
String? _valueOf(List<String> lines, RegExp label) {
  for (var i = 0; i < lines.length; i++) {
    if (!label.hasMatch(lines[i])) continue;
    var rest = lines[i];
    for (final r in _labels) {
      rest = rest.replaceAll(r, ' ');
    }
    rest = _strip(rest.replaceAll(RegExp(r'\s+'), ' '));
    if (rest.isNotEmpty) return rest;
    if (i + 1 < lines.length && !_isLabelLine(lines[i + 1])) {
      final next = _strip(lines[i + 1]);
      if (next.isNotEmpty) return next;
    }
  }
  return null;
}

int? _lineOf(List<String> lines, RegExp label) {
  for (var i = 0; i < lines.length; i++) {
    if (label.hasMatch(lines[i])) return i;
  }
  return null;
}

final _datePatterns = [
  RegExp(r'\d{4}[-/.]\d{1,2}[-/.]\d{1,2}'),
  RegExp(r'[A-Za-zÀ-ÿ]{3,}\.?\s+\d{1,2},?\s+\d{4}'),
  RegExp(r'\d{1,2}\s+[A-Za-zÀ-ÿ]{3,}\.?,?\s+\d{4}'),
  RegExp(r'\d{1,2}[/.-]\d{1,2}[/.-]\d{4}'),
];

/// Every date printed in [s], left to right.
List<_Printed> _allPrinted(String s) {
  final found = <RegExpMatch>[for (final r in _datePatterns) ...r.allMatches(s)]
    ..sort((a, b) => a.start.compareTo(b.start));
  final out = <_Printed>[];
  var end = 0;
  for (final m in found) {
    if (m.start < end) continue;
    final p = _printed(m[0]);
    if (p == null) continue;
    out.add(p);
    end = m.end;
  }
  return out;
}

/// A date as printed: already certain, or two numbers whose order is open.
class _Printed {
  const _Printed.fixed(DateTime this.fixed) : a = 0, b = 0, year = 0;
  const _Printed.numeric(this.a, this.b, this.year) : fixed = null;
  final DateTime? fixed;
  final int a, b, year;
  bool get isNumeric => fixed == null;
}

/// Month name prefixes, English and French, longest first.
const _months = <(String, int)>[
  ('juil', 7),
  ('juin', 6),
  ('jan', 1),
  ('feb', 2),
  ('fév', 2),
  ('fev', 2),
  ('mar', 3),
  ('apr', 4),
  ('avr', 4),
  ('may', 5),
  ('mai', 5),
  ('jun', 6),
  ('jul', 7),
  ('aug', 8),
  ('aoû', 8),
  ('aou', 8),
  ('sep', 9),
  ('oct', 10),
  ('nov', 11),
  ('dec', 12),
  ('déc', 12),
];

int? _month(String word) {
  final w = word.toLowerCase();
  for (final (k, m) in _months) {
    if (w.startsWith(k)) return m;
  }
  return null;
}

DateTime? _valid(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1) return null;
  if (d > DateTime(y, m + 1, 0).day) return null;
  return DateTime(y, m, d);
}

_Printed? _printed(String? s) {
  if (s == null) return null;
  final iso = RegExp(r'(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})').firstMatch(s);
  if (iso != null) {
    final d = _valid(
      int.parse(iso[1]!),
      int.parse(iso[2]!),
      int.parse(iso[3]!),
    );
    return d == null ? null : _Printed.fixed(d);
  }
  final monthFirst = RegExp(
    r'([A-Za-zÀ-ÿ]{3,})\.?\s+(\d{1,2}),?\s+(\d{4})',
  ).firstMatch(s);
  if (monthFirst != null) {
    final m = _month(monthFirst[1]!);
    final d = m == null
        ? null
        : _valid(int.parse(monthFirst[3]!), m, int.parse(monthFirst[2]!));
    if (d != null) return _Printed.fixed(d);
  }
  final dayFirst = RegExp(
    r'(\d{1,2})\s+([A-Za-zÀ-ÿ]{3,})\.?,?\s+(\d{4})',
  ).firstMatch(s);
  if (dayFirst != null) {
    final m = _month(dayFirst[2]!);
    final d = m == null
        ? null
        : _valid(int.parse(dayFirst[3]!), m, int.parse(dayFirst[1]!));
    if (d != null) return _Printed.fixed(d);
  }
  final numeric = RegExp(r'(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})').firstMatch(s);
  if (numeric != null) {
    return _Printed.numeric(
      int.parse(numeric[1]!),
      int.parse(numeric[2]!),
      int.parse(numeric[3]!),
    );
  }
  return null;
}

DateTime? _read(_Printed? p, {required bool dayFirst}) {
  if (p == null) return null;
  if (!p.isNumeric) return p.fixed;
  return dayFirst ? _valid(p.year, p.b, p.a) : _valid(p.year, p.a, p.b);
}

DateTime _plusMonths(DateTime d, int months) {
  final total = d.month - 1 + months;
  final y = d.year + total ~/ 12;
  final m = total % 12 + 1;
  final last = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d.day > last ? last : d.day);
}

/// Expiry after effective, for a term of 1 to 13 months.
bool _isTerm(DateTime e, DateTime x) =>
    x.isAfter(e) &&
    !x.isBefore(_plusMonths(e, 1)) &&
    !x.isAfter(_plusMonths(e, 13));

/// Settles day/month order for the card's numeric dates:
/// 1. a first number over 12 means day-first, a second over 12 month-first;
/// 2. otherwise keep the readings that give a 1–13 month term;
/// 3. both survive: day-first on a card with French labels, else
///    month-first;
/// 4. none survives: both dates stay blank.
(DateTime?, DateTime?) _resolve(_Printed? e, _Printed? x, bool french) {
  final numeric = [e, x].whereType<_Printed>().where((p) => p.isNumeric);
  if (numeric.isEmpty) {
    final ef = e?.fixed, xf = x?.fixed;
    // Printed dates still have to make a term.
    if (ef != null && xf != null && !xf.isAfter(ef)) return (null, null);
    return (ef, xf);
  }

  bool? decided;
  if (numeric.any((p) => p.a > 12)) {
    decided = true;
  } else if (numeric.any((p) => p.b > 12)) {
    decided = false;
  }
  // The preferred order first.
  final orders = decided != null
      ? [decided]
      : (french ? [true, false] : [false, true]);

  if (e == null || x == null) {
    // One date: nothing to check it against, so a numeric one is read only
    // when a number over 12 settles the order; otherwise it stays blank.
    if (decided == null) return (e?.fixed, x?.fixed);
    return (_read(e, dayFirst: decided), _read(x, dayFirst: decided));
  }
  for (final dayFirst in orders) {
    final ed = _read(e, dayFirst: dayFirst);
    final xd = _read(x, dayFirst: dayFirst);
    if (ed != null && xd != null && _isTerm(ed, xd)) return (ed, xd);
  }
  return (null, null);
}

/// Reads a pink slip from the phone's recognised text; null when nothing
/// card-like was found.
InsuranceCardDraft? parseInsuranceCardText(List<String> rawLines) {
  final lines = [
    for (final l in rawLines)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (lines.isEmpty) return null;
  final text = lines.join('\n');
  final french = _frenchLabel.hasMatch(text);

  var policy = _valueOf(lines, _policyLabel);
  if (policy != null && !RegExp(r'\d').hasMatch(policy)) policy = null;

  final _Printed? printedEffective, printedExpiry;
  final effectiveLine = _lineOf(lines, _effectiveLabel);
  if (effectiveLine != null && effectiveLine == _lineOf(lines, _expiryLabel)) {
    // Both labels on one line (or a header row over the values): the first
    // date is the effective date, the second the expiry.
    final dates = _allPrinted(_valueOf(lines, _effectiveLabel) ?? '');
    printedEffective = dates.isNotEmpty ? dates[0] : null;
    printedExpiry = dates.length > 1 ? dates[1] : null;
  } else {
    printedEffective = _printed(_valueOf(lines, _effectiveLabel));
    printedExpiry = _printed(_valueOf(lines, _expiryLabel));
  }
  final (effective, expiry) = _resolve(printedEffective, printedExpiry, french);

  String? vin;
  for (final l in lines) {
    for (final m in _vin.allMatches(l.toUpperCase())) {
      final v = m[0]!;
      if (RegExp(r'\d').hasMatch(v) && RegExp(r'[A-Z]').hasMatch(v)) {
        vin = v;
        break;
      }
    }
    if (vin != null) break;
  }

  String? year, make, model;
  for (final l in lines) {
    if (_isLabelLine(l)) continue;
    final m = _vehicle.firstMatch(l);
    if (m == null) continue;
    year = m[1];
    make = m[2];
    model = m[3]!.trim();
    break;
  }

  final draft = InsuranceCardDraft(
    source: DraftSource.onDeviceParser,
    insurer: _valueOf(lines, _insurerLabel),
    policyNumber: policy,
    effectiveDate: effective,
    expiryDate: expiry,
    vin: vin,
    vehicleYear: year,
    vehicleMake: make,
    vehicleModel: model,
    namedInsured: _valueOf(lines, _insuredLabel),
    rawText: text,
  );
  return draft.isEmpty ? null : draft;
}
