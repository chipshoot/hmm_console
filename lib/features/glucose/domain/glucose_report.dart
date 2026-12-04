import '../../activity/domain/offset_date_time.dart';
import 'glucose_range.dart';
import 'glucose_reading.dart';
import 'glucose_trends.dart';
import 'glucose_units.dart';

/// The report's ready-made periods, in days (the same as Trends).
enum GlucoseReportPreset {
  twoWeeks(14),
  month(30),
  quarter(91);

  const GlucoseReportPreset(this.days);

  final int days;
}

/// The longest custom report period.
const kGlucoseReportMaxDays = 365;

DateTime _wallDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// [p]'s window ending on [today]'s date.
TrendWindow reportPresetWindow(GlucoseReportPreset p, DateTime today) {
  final last = _wallDay(today);
  return TrendWindow(
    firstDay: last.subtract(Duration(days: p.days - 1)),
    lastDay: last,
  );
}

/// A custom window from [first] to [last], in either order: it ends no later
/// than [today] and spans at most [kGlucoseReportMaxDays] days.
TrendWindow customReportWindow(DateTime first, DateTime last, DateTime today) {
  var a = _wallDay(first), b = _wallDay(last);
  if (a.isAfter(b)) (a, b) = (b, a);
  final t = _wallDay(today);
  if (b.isAfter(t)) b = t;
  if (a.isAfter(b)) a = b;
  final earliest = b.subtract(const Duration(days: kGlucoseReportMaxDays - 1));
  if (a.isBefore(earliest)) a = earliest;
  return TrendWindow(firstDay: a, lastDay: b);
}

/// The Trends period whose chart axis and grain suit a [days]-long window.
TrendPeriod reportChartPeriod(int days) => days <= 14
    ? TrendPeriod.week
    : days <= 30
    ? TrendPeriod.month
    : days <= 91
    ? TrendPeriod.quarter
    : TrendPeriod.year;

/// One reading line of the report.
class GlucoseReportRow {
  const GlucoseReportRow({
    required this.id,
    required this.takenAt,
    required this.glucose,
    required this.tag,
    required this.band,
    required this.firstOfDay,
  });

  final String id;
  final OffsetDateTime takenAt;
  final GlucoseValue glucose;
  final GlucoseContext? tag;

  /// Null without a target range.
  final GlucoseBand? band;

  /// The newest reading of its day, so the date is shown on it.
  final bool firstOfDay;
}

/// What the doctor report shows, independent of how it is drawn (so a PDF
/// can be made from it later).
class GlucoseReport {
  const GlucoseReport({
    required this.window,
    required this.unit,
    required this.range,
    required this.patientName,
    this.patientEnglishName,
    required this.preparedAt,
    required this.stats,
    required this.lowest,
    required this.highest,
    required this.bandCounts,
    required this.tagCounts,
    required this.rows,
  });

  final TrendWindow window;
  final GlucoseUnit unit;
  final GlucoseRange? range;

  /// The "me" contact's name as written (native script).
  final String? patientName;

  /// The "me" contact's English name, when one is set.
  final String? patientEnglishName;
  final DateTime preparedAt;

  /// The same numbers as Trends for this window.
  final TrendStats stats;

  /// At display precision; null when there are no readings.
  final num? lowest;
  final num? highest;

  /// Empty without a target range.
  final Map<GlucoseBand, int> bandCounts;

  /// In `GlucoseContext.values` order, only tags that occur.
  final Map<GlucoseContext, int> tagCounts;

  /// Newest first; drafts left out.
  final List<GlucoseReportRow> rows;

  bool get isEmpty => stats.count == 0;

  /// The name to print for a report in [languageCode]: the English name for
  /// English, the native name otherwise; each falls back to the other.
  /// Blank names count as missing.
  String? patientNameFor(String languageCode) {
    String? clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();
    final native = clean(patientName);
    final english = clean(patientEnglishName);
    return languageCode == 'en' ? english ?? native : native ?? english;
  }
}

GlucoseReport buildGlucoseReport({
  required List<GlucoseReading> readings,
  required TrendWindow window,
  required GlucoseRange? range,
  required GlucoseUnit unit,
  String? patientName,
  String? patientEnglishName,
  required DateTime preparedAt,
}) {
  final inWindow = readingsIn(readings, window);
  num? lowest, highest;
  final bands = <GlucoseBand, int>{};
  final tags = <GlucoseContext, int>{};
  for (final r in inWindow) {
    final v = displayRound(r.glucose.inUnit(unit).toDouble(), unit);
    if (lowest == null || v < lowest) lowest = v;
    if (highest == null || v > highest) highest = v;
    final b = bandFor(r.glucose, range);
    if (b != null) bands[b] = (bands[b] ?? 0) + 1;
    final c = r.context;
    if (c != null) tags[c] = (tags[c] ?? 0) + 1;
  }
  final rows = <GlucoseReportRow>[];
  DateTime? lastDay;
  for (final r in inWindow.reversed) {
    final day = r.takenAt.wallDate;
    rows.add(
      GlucoseReportRow(
        id: r.id,
        takenAt: r.takenAt,
        glucose: r.glucose,
        tag: r.context,
        band: bandFor(r.glucose, range),
        firstOfDay: day != lastDay,
      ),
    );
    lastDay = day;
  }
  return GlucoseReport(
    window: window,
    unit: unit,
    range: range,
    patientName: patientName,
    patientEnglishName: patientEnglishName,
    preparedAt: preparedAt,
    stats: trendStats(inWindow, range, unit),
    lowest: lowest,
    highest: highest,
    bandCounts: {for (final b in GlucoseBand.values) b: ?bands[b]},
    tagCounts: {for (final c in GlucoseContext.values) c: ?tags[c]},
    rows: rows,
  );
}

/// A health case's readings period as a report window: null unless both
/// ends are set; otherwise sorted and clamped like a custom report period.
TrendWindow? caseReadingsWindow(DateTime? from, DateTime? to, DateTime today) =>
    from == null || to == null ? null : customReportWindow(from, to, today);

final _day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

DateTime? _parseDay(String? s) {
  final m = s == null ? null : _day.firstMatch(s);
  if (m == null) return null;
  final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  // Reject dates that roll over, such as 2026-02-31.
  return d.month == int.parse(m[2]!) ? d : null;
}

String _formatDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The report window named by a link's `from` and `to` (`yyyy-MM-dd`),
/// sorted and clamped like a custom period; null when either is missing or
/// unreadable.
TrendWindow? reportWindowFromQuery(Map<String, String> q, DateTime today) =>
    caseReadingsWindow(_parseDay(q['from']), _parseDay(q['to']), today);

/// The query that opens the report on [w], e.g. `from=2026-11-01&to=2026-11-30`.
String reportQuery(TrendWindow w) =>
    'from=${_formatDay(w.firstDay)}&to=${_formatDay(w.lastDay)}';
