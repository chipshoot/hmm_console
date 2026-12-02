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
final _strongLabel = RegExp(
  r'\b(appointment|appt|scheduled|visit|booked)',
  caseSensitive: false,
);
final _weakLabel = RegExp(r'\b(date|time|when)\b', caseSensitive: false);
final _arrivLabel = RegExp(r'\barriv', caseSensitive: false);
// Dates that are never the appointment: a birth date, the letter's print or
// referral date.
final _notAppointment = RegExp(
  r'\b(birth|dob|born|printed|referr|issued|letter date)',
  caseSensitive: false,
);
final _atWord = RegExp(r'\bat\b', caseSensitive: false);

/// How strongly a line says it holds the appointment's date or time: an
/// appointment/visit word beats date/time, which beats arrival; birth and
/// letter dates never count (-1).
int _labelRank(String l) {
  if (_notAppointment.hasMatch(l)) return -1;
  if (_strongLabel.hasMatch(l)) return 3;
  if (_arrivLabel.hasMatch(l)) return 1;
  if (_weakLabel.hasMatch(l)) return 2;
  return 0;
}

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
// The street type (and an optional direction, "Avenue East") must end the
// street part: at the line's end, before a comma, a postal or ZIP code, or
// a city and province ("Toronto, ON"), so "with Dr. Li" isn't a street.
final _street = RegExp(
  r'\b\d{1,6}\s+[A-Za-z0-9 .\x27\-]+?\b(road|rd|street|st|avenue|ave|boulevard|blvd|drive|dr|way|crescent|cres|court|ct|lane|ln|parkway|pkwy|highway|hwy|place|pl|square|sq)\b\.?(?:\s+(?:east|west|north|south|[ewns])\b\.?)?(?=\s*(?:,|$|[A-Za-z]\d[A-Za-z]|\d{5}|(?:unit|suite)\b)|(?:\s+[A-Za-z]+){1,3},?\s+(?:ON|QC|BC|AB|MB|SK|NS|NB|NL|PE|YT|NT|NU)\b)',
  caseSensitive: false,
);
final _postal = RegExp(r'\b[A-Z]\d[A-Z]\s?\d[A-Z]\d\b|\b\d{5}(?:-\d{4})?\b');
final _inside = RegExp(
  r'\b(building|bldg|floor|level|room|rm|suite|wing|tower|pavilion)\b',
  caseSensitive: false,
);
final _url = RegExp(r'https?://\S+', caseSensitive: false);
// "teams" or "by phone" alone are everyday words ("our care teams", "let us
// know by phone"); only clearer phrases set the type.
final _video = RegExp(
  r'\b(virtual (?:visit|appointment|care)|video (?:visit|appointment|call)|zoom|microsoft teams|webex|meet\.google|teams\.microsoft)',
  caseSensitive: false,
);
final _phoneMode = RegExp(
  r'telephone (?:appointment|visit|consultation)|phone (?:appointment|visit|consultation)|we will call you',
  caseSensitive: false,
);
final _instruction = RegExp(
  r'\b(fast|fasting|do not eat|nothing to eat|do not drink|bring|wear|parking|medications?)\b',
  caseSensitive: false,
);
final _fax = RegExp(r'\bfax\b', caseSensitive: false);

// Lines that start the patient's own block (name, mailing address): their
// address and phone are never the appointment's.
final _patientLead = RegExp(
  r'^\s*(patient(?: name)?|name|re|to|attn)\s*[:\-]|\b(mr|mrs|ms|miss|mx)\.?\s+[A-Z]',
  caseSensitive: false,
);
final _patientField = RegExp(
  r'\b(dob|date of birth|health card|ohip|mrn|chart (?:no|number|#))\b',
  caseSensitive: false,
);
final _dear = RegExp(r'^\s*dear\b', caseSensitive: false);
// A person's name on its own line, title or not: "JOHN SMITH",
// "John A. Smith", "Smith, John". Two to four name words, no digits.
final _personName = RegExp(
  r"^[A-Za-z][A-Za-z'\-]*\.?(?:,?\s+[A-Za-z][A-Za-z'\-]*\.?){1,3}$",
);
final _notPersonWord = RegExp(
  r'\b(dr|doctor|md|dds|physicians?|family|practice|associates|group|dental|clinic|department|dept|services?|programs?|unit|imaging|appointment|date|time|location|floor|room|building|road|street|avenue|drive)\b',
  caseSensitive: false,
);

bool _isPersonName(String l) =>
    _personName.hasMatch(l) &&
    !_notPersonWord.hasMatch(l) &&
    !_orgWord.hasMatch(l);
// Says where to go: the address on or just under it is the appointment's.
final _placeLabel = RegExp(
  r'^\s*(location|where|place|site|venue)\b|\b(come to|report to|go to|held at|take place at|located at)\b',
  caseSensitive: false,
);
final _orgWord = RegExp(
  r'\b(hospital|health|clinic|centre|center|medical|sciences|institute|imaging|laborator(?:y|ies))\b',
  caseSensitive: false,
);

/// Indexes of the lines that belong to the patient's block: up to two lines
/// after a patient name or label, the lines around a DOB or health-card
/// line, and the mailing lines just above "Dear …" (back to a date or an
/// organisation line).
Set<int> _patientLines(List<String> ls) {
  final out = <int>{};
  for (var i = 0; i < ls.length; i++) {
    final l = ls[i];
    if (_dear.hasMatch(l)) {
      for (var j = i - 1; j >= 0 && j >= i - 3; j--) {
        if (_datesIn(ls[j], j).isNotEmpty || _orgWord.hasMatch(ls[j])) break;
        // A street right under an organisation line is its address.
        if (j > 0 && _street.hasMatch(ls[j]) && _orgWord.hasMatch(ls[j - 1])) {
          break;
        }
        out.add(j);
      }
    } else if (_patientLead.hasMatch(l)) {
      for (var j = i; j < ls.length && j <= i + 2; j++) {
        out.add(j);
      }
    } else if (i + 1 < ls.length &&
        _isPersonName(l) &&
        _street.hasMatch(ls[i + 1])) {
      // A bare name right above a street line: a mailing block.
      for (var j = i; j < ls.length && j <= i + 2; j++) {
        out.add(j);
      }
    } else if (_patientField.hasMatch(l)) {
      for (var j = i - 1; j <= i + 1; j++) {
        if (j >= 0 && j < ls.length) out.add(j);
      }
    }
  }
  return out;
}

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
  final patient = _patientLines(ls);

  // Date: a labelled line wins over, e.g., the letter's own date.
  final found = [for (var i = 0; i < ls.length; i++) ..._datesIn(ls[i], i)];
  _Found? chosen;
  var best = 0;
  // A label alone on the line above ("Date:" then "10 December 2026").
  int rankAt(int i) {
    final own = _labelRank(ls[i]);
    if (own != 0 || i == 0 || !ls[i - 1].endsWith(':')) return own;
    return _labelRank(ls[i - 1]);
  }

  for (final f in found) {
    final r = rankAt(f.line);
    if (r > best) {
      best = r;
      chosen = f;
    }
  }
  chosen ??= [
    for (final f in found)
      if (rankAt(f.line) >= 0) f,
  ].lastOrNull;

  // Time: on the date's line after the date, else a labelled line, else
  // the first time on any line that isn't about arriving by.
  ({int h, int m})? time;
  if (chosen != null) {
    time = _timeIn(ls[chosen.line], from: chosen.end);
  }
  if (time == null) {
    // The best-labelled line with a time. On an arrival line only the time
    // before "arrive" counts ("9:30 AM (Arrive by 9:15 AM)"); a label alone
    // on the line above ("Time:") counts for the line under it.
    var bestRank = 0;
    for (var i = 0; i < ls.length; i++) {
      final arriv = _arrivLabel.firstMatch(ls[i]);
      final l = arriv == null ? ls[i] : ls[i].substring(0, arriv.start);
      if (_notAppointment.hasMatch(l)) continue;
      int rankOf(String x) => _strongLabel.hasMatch(x)
          ? 3
          : _weakLabel.hasMatch(x)
          ? 2
          : _atWord.hasMatch(x)
          ? 1
          : 0;
      var r = rankOf(l);
      if (r == 0 && i > 0 && ls[i - 1].endsWith(':')) r = rankOf(ls[i - 1]);
      if (r <= bestRank) continue;
      final t = _timeIn(l);
      if (t != null) {
        time = t;
        bestRank = r;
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
  final notPatient = [
    for (var i = 0; i < ls.length; i++)
      if (!patient.contains(i)) ls[i],
  ];
  final phoneLines = [
    ...notPatient.where(
      (l) => RegExp(
        r'\b(tel|phone|call|questions|contact)\b',
        caseSensitive: false,
      ).hasMatch(l),
    ),
    ...notPatient,
  ];
  for (final l in phoneLines) {
    if (_fax.hasMatch(l)) continue;
    final m = _phone.firstMatch(l);
    if (m != null) {
      phone = _clean(m[1]);
      break;
    }
  }

  // Address: never the patient's; a line under "Location:" / "Please come
  // to" beats one next to a hospital or clinic name, which beats any other.
  String? address;
  var addressRank = 0;
  for (var i = 0; i < ls.length; i++) {
    if (!_street.hasMatch(ls[i])) continue;
    bool near(RegExp r, int back) {
      for (var j = i - back; j <= i; j++) {
        if (j >= 0 && r.hasMatch(ls[j])) return true;
      }
      return false;
    }

    final labelled = near(_placeLabel, 2);
    if (patient.contains(i) && !labelled) continue;
    final rank = labelled ? 3 : (near(_orgWord, 2) ? 2 : 1);
    if (rank <= addressRank) continue;
    addressRank = rank;
    var a = ls[i];
    // A street line followed by a city/postal line belongs together.
    if (!_postal.hasMatch(a) &&
        i + 1 < ls.length &&
        _postal.hasMatch(ls[i + 1])) {
      a = '$a, ${ls[i + 1]}';
    }
    address = a;
  }
  // A phone number printed after the address isn't part of it.
  address = _clean(
    address?.replaceAll(_phone, '').replaceAll(RegExp(r'[\s,.;:\-]+$'), ''),
  );

  String? inside;
  for (final l in notPatient) {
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

/// TEMPORARY, for the test readout: the line indexes the reader treats as
/// the patient's own block.
Set<int> appointmentSheetPatientLines(List<String> lines) =>
    _patientLines([for (final l in lines) l.trim()]);
