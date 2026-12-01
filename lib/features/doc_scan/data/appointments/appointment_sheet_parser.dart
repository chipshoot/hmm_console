import '../../../calendar/domain/calendar_event.dart';
import '../../domain/appointments/appointment_sheet_type.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';

/// Reads an appointment letter on the phone: OCR lines, then patterns.
class AppointmentSheetParserReader implements DocReader<AppointmentSheetDraft> {
  const AppointmentSheetParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<AppointmentSheetDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseAppointmentSheet(text.lines);
  }
}

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};
const _monthWord =
    r'(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?';

final _iso = RegExp(r'\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b');
final _dmy = RegExp(r'\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})\b');
final _mdy = RegExp(
  '\\b$_monthWord\\s+(\\d{1,2})(?:st|nd|rd|th)?,?\\s+(\\d{4})\\b',
  caseSensitive: false,
);
final _dMonY = RegExp(
  '\\b(\\d{1,2})(?:st|nd|rd|th)?\\s+$_monthWord,?\\s+(\\d{4})\\b',
  caseSensitive: false,
);
final _time = RegExp(
  r'\b(\d{1,2})(?:[:h](\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?(?![\d/])',
  caseSensitive: false,
);
final _dateLabel = RegExp(
  r'\b(appointment|appt|date|time|when|scheduled|visit|arriv)',
  caseSensitive: false,
);
final _timeLabel = RegExp(
  r'\b(time|appointment|appt|at)\b',
  caseSensitive: false,
);
final _arriveBy = RegExp(
  r'arriv\w*\s+(?:no later than\s+)?by',
  caseSensitive: false,
);
final _arriveEarly = RegExp(
  r'arriv\w*\D{0,25}?(\d{1,3})\s*(?:minutes?|mins?)\b',
  caseSensitive: false,
);
final _titleLabel = RegExp(
  r'^\s*(clinic|department|dept\.?|service|program|unit)\s*[:\-]\s*(.+?)\s*$',
  caseSensitive: false,
);
final _doctor = RegExp(
  r"\b(Dr\.?|Doctor)\s+([A-Z][\w'\-]+(?:\s+[A-Z][\w'\-]+){0,3})",
);
final _doctorLabel = RegExp(
  r'^\s*(physician|provider|practitioner|doctor)\s*[:\-]\s*(.+?)\s*$',
  caseSensitive: false,
);
final _phone = RegExp(
  r'(\(?\d{3}\)?[\s.\-]?\d{3}[\s.\-]\d{4})(?:\s*(?:x|ext\.?)\s*\d+)?',
);
final _street = RegExp(
  r'\b\d{1,6}\s+[A-Za-z0-9 .\x27\-]+\b(road|rd|street|st|avenue|ave|boulevard|blvd|drive|dr|way|crescent|cres|court|ct|lane|ln|parkway|pkwy|highway|hwy|place|pl|square|sq)\b\.?',
  caseSensitive: false,
);
final _postal = RegExp(r'\b[A-Z]\d[A-Z]\s?\d[A-Z]\d\b|\b\d{5}(?:-\d{4})?\b');
final _inside = RegExp(
  r'\b(building|bldg|floor|level|room|rm|suite|wing|tower|pavilion)\b',
  caseSensitive: false,
);
final _url = RegExp(r'https?://\S+', caseSensitive: false);
final _video = RegExp(
  r'\b(virtual|video|zoom|teams|webex|meet\.google|telehealth video)\b',
  caseSensitive: false,
);
final _phoneMode = RegExp(
  r'telephone appointment|phone appointment|we will call you|by telephone|by phone',
  caseSensitive: false,
);
final _instruction = RegExp(
  r'\b(fast|fasting|do not eat|nothing to eat|do not drink|bring|wear|parking|medications?)\b',
  caseSensitive: false,
);
final _fax = RegExp(r'\bfax\b', caseSensitive: false);

/// One date found on a line, with where it sits.
typedef _Found = ({DateTime date, int line, int end});

DateTime? _validDate(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final dt = DateTime(y, m, d);
  return dt.month == m ? dt : null;
}

List<_Found> _datesIn(String s, int line) {
  final out = <_Found>[];
  for (final m in _iso.allMatches(s)) {
    final d = _validDate(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    if (d != null) out.add((date: d, line: line, end: m.end));
  }
  for (final m in _dmy.allMatches(s)) {
    final a = int.parse(m[1]!), b = int.parse(m[2]!), y = int.parse(m[3]!);
    // Day first unless that can't be (13/..); month-first when the second
    // number can't be a month.
    final d = a > 12
        ? _validDate(y, b, a)
        : b > 12
        ? _validDate(y, a, b)
        : _validDate(y, b, a);
    if (d != null) out.add((date: d, line: line, end: m.end));
  }
  for (final m in _mdy.allMatches(s)) {
    final mon = _months[m[1]!.toLowerCase().substring(0, 3)]!;
    final d = _validDate(int.parse(m[3]!), mon, int.parse(m[2]!));
    if (d != null) out.add((date: d, line: line, end: m.end));
  }
  for (final m in _dMonY.allMatches(s)) {
    final mon = _months[m[2]!.toLowerCase().substring(0, 3)]!;
    final d = _validDate(int.parse(m[3]!), mon, int.parse(m[1]!));
    if (d != null) out.add((date: d, line: line, end: m.end));
  }
  return out;
}

/// Hour and minute from the first time-looking token in [s] after [from]:
/// "9:30 AM", "09:30", "9h30", "2 PM". A bare number needs am/pm.
({int h, int m})? _timeIn(String s, {int from = 0}) {
  for (final m in _time.allMatches(s, from)) {
    final hasMin = m[2] != null;
    final ampm = m[3]?.toLowerCase().replaceAll('.', '');
    if (!hasMin && ampm == null) continue;
    var h = int.parse(m[1]!);
    final min = hasMin ? int.parse(m[2]!) : 0;
    if (h > 23 || min > 59) continue;
    if (ampm == 'pm' && h < 12) h += 12;
    if (ampm == 'am' && h == 12) h = 0;
    return (h: h, m: min);
  }
  return null;
}

String? _clean(String? s) {
  final t = s?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return t == null || t.isEmpty ? null : t;
}

/// Reads an appointment letter's OCR lines. Pattern-based, on the phone.
AppointmentSheetDraft parseAppointmentSheet(List<String> lines) {
  final ls = [for (final l in lines) l.trim()];

  // Date: a labelled line wins over, e.g., the letter's own date.
  final found = [for (var i = 0; i < ls.length; i++) ..._datesIn(ls[i], i)];
  _Found? chosen;
  for (final f in found) {
    if (_dateLabel.hasMatch(ls[f.line])) {
      chosen = f;
      break;
    }
  }
  chosen ??= found.isEmpty ? null : found.last;

  // Time: on the date's line after the date, else a labelled line, else
  // the first time on any line that isn't about arriving by.
  ({int h, int m})? time;
  if (chosen != null) {
    time = _timeIn(ls[chosen.line], from: chosen.end);
  }
  if (time == null) {
    for (final l in ls) {
      if (_timeLabel.hasMatch(l) && !_arriveBy.hasMatch(l)) {
        time = _timeIn(l);
        if (time != null) break;
      }
    }
  }
  DateTime? start;
  if (chosen != null) {
    final d = chosen.date;
    start = time == null ? d : DateTime(d.year, d.month, d.day, time.h, time.m);
  }

  // Arrive early: "arrive 15 minutes early", or "arrive by 9:15" before the
  // start.
  int? early;
  for (final l in ls) {
    if (_arriveBy.hasMatch(l) && start != null && time != null) {
      final by = _timeIn(l, from: _arriveBy.firstMatch(l)!.end);
      if (by != null) {
        final diff = (time.h * 60 + time.m) - (by.h * 60 + by.m);
        if (diff > 0 && diff <= 180) early = diff;
      }
    } else {
      final m = _arriveEarly.firstMatch(l);
      if (m != null && RegExp('early', caseSensitive: false).hasMatch(l)) {
        early = int.parse(m[1]!);
      }
    }
    if (early != null) break;
  }

  String? title;
  String? doctor;
  for (final l in ls) {
    title ??= _clean(_titleLabel.firstMatch(l)?[2]);
    doctor ??= _clean(_doctorLabel.firstMatch(l)?[2]);
  }
  if (doctor == null) {
    for (final l in ls) {
      final m = _doctor.firstMatch(l);
      if (m != null) {
        doctor = _clean('${m[1]!.startsWith('Dr') ? 'Dr.' : 'Dr.'} ${m[2]}');
        break;
      }
    }
  }

  // Phone: a line about calling first; never a fax line.
  String? phone;
  final phoneLines = [
    ...ls.where(
      (l) => RegExp(
        r'\b(tel|phone|call|questions|contact)\b',
        caseSensitive: false,
      ).hasMatch(l),
    ),
    ...ls,
  ];
  for (final l in phoneLines) {
    if (_fax.hasMatch(l)) continue;
    final m = _phone.firstMatch(l);
    if (m != null) {
      phone = _clean(m[1]);
      break;
    }
  }

  String? address;
  for (var i = 0; i < ls.length && address == null; i++) {
    if (_street.hasMatch(ls[i])) {
      address = ls[i];
      // A street line followed by a city/postal line belongs together.
      if (!_postal.hasMatch(address) &&
          i + 1 < ls.length &&
          _postal.hasMatch(ls[i + 1])) {
        address = '$address, ${ls[i + 1]}';
      }
    }
  }
  address = _clean(address);

  String? inside;
  for (final l in ls) {
    if (_inside.hasMatch(l) && l != address && !_street.hasMatch(l)) {
      inside = _clean(l);
      break;
    }
  }

  final link = _clean(_url.firstMatch(ls.join('\n'))?[0]);
  final all = ls.join('\n');
  final AppointmentMode? mode = _video.hasMatch(all) || (link != null)
      ? AppointmentMode.video
      : _phoneMode.hasMatch(all)
      ? AppointmentMode.phone
      : null;

  final instr = [
    for (final l in ls)
      if (_instruction.hasMatch(l) && !_fax.hasMatch(l)) l,
  ];

  return AppointmentSheetDraft(
    start: start,
    title: title,
    doctor: doctor,
    phone: phone,
    address: address,
    whereInside: inside,
    arriveEarlyMinutes: early,
    mode: mode,
    meetingLink: mode == AppointmentMode.video ? link : null,
    instructions: instr.isEmpty ? null : instr.join('\n'),
    rawText: ls.join('\n'),
  );
}
