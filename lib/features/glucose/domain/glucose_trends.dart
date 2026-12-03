import 'glucose_range.dart';
import 'glucose_reading.dart';
import 'glucose_units.dart';

/// The periods the trends screen offers.
enum TrendPeriod {
  week(7),
  month(30),
  quarter(91),
  year(365),
  all(null);

  const TrendPeriod(this.days);

  /// Length in days; null for [all] (first reading to today).
  final int? days;
}

/// A run of whole wall-clock days, both ends included. Dates are
/// `DateTime.utc(y, m, d)`, like `OffsetDateTime.wallDate`.
class TrendWindow {
  const TrendWindow({required this.firstDay, required this.lastDay});

  final DateTime firstDay;
  final DateTime lastDay;

  int get days => lastDay.difference(firstDay).inDays + 1;

  bool contains(DateTime day) =>
      !day.isBefore(firstDay) && !day.isAfter(lastDay);

  @override
  bool operator ==(Object other) =>
      other is TrendWindow &&
      other.firstDay == firstDay &&
      other.lastDay == lastDay;

  @override
  int get hashCode => Object.hash(firstDay, lastDay);
}

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// The window for [p] ending on [today]. For [TrendPeriod.all] it starts
/// at [firstReadingDay], or today when there is none.
TrendWindow trendWindow(
  TrendPeriod p,
  DateTime today, {
  DateTime? firstReadingDay,
}) {
  final last = _day(today);
  final days = p.days;
  if (days == null) {
    final first = firstReadingDay == null ? last : _day(firstReadingDay);
    return TrendWindow(
      firstDay: first.isAfter(last) ? last : first,
      lastDay: last,
    );
  }
  return TrendWindow(
    firstDay: last.subtract(Duration(days: days - 1)),
    lastDay: last,
  );
}

/// The same number of days just before [w]; null for [TrendPeriod.all].
TrendWindow? previousWindow(TrendPeriod p, TrendWindow w) {
  if (p.days == null) return null;
  final last = w.firstDay.subtract(const Duration(days: 1));
  return TrendWindow(
    firstDay: last.subtract(Duration(days: w.days - 1)),
    lastDay: last,
  );
}

/// The non-draft readings recorded on a day inside [w], oldest first.
List<GlucoseReading> readingsIn(List<GlucoseReading> rs, TrendWindow w) => [
  for (final r in rs)
    if (!r.draft && w.contains(r.takenAt.wallDate)) r,
]..sort((a, b) => a.takenAt.utc.compareTo(b.takenAt.utc));

/// How finely points are drawn.
enum TrendGrain { reading, day, week }

/// Above this many readings, a week or month is drawn as daily points.
const kTrendMaxReadingPoints = 300;

/// Above this many days, All is drawn as weekly points.
const kTrendMaxDailyDays = 400;

TrendGrain trendGrain(TrendPeriod p, int readingCount, int spanDays) =>
    switch (p) {
      TrendPeriod.week || TrendPeriod.month =>
        readingCount > kTrendMaxReadingPoints
            ? TrendGrain.day
            : TrendGrain.reading,
      TrendPeriod.quarter || TrendPeriod.year => TrendGrain.day,
      TrendPeriod.all =>
        spanDays > kTrendMaxDailyDays ? TrendGrain.week : TrendGrain.day,
    };

/// One point on the chart, in the display unit.
class TrendPoint {
  const TrendPoint({
    required this.x,
    required this.value,
    required this.count,
    required this.startsSegment,
    this.low,
    this.high,
    this.context,
  });

  /// The reading's wall time, or the day / week's (Monday) wall date.
  final DateTime x;

  /// The reading, or the day / week average.
  final double value;

  /// Lowest and highest reading of the day / week; null for a reading.
  final double? low;
  final double? high;

  /// Readings behind the point (1 for a reading).
  final int count;

  /// The reading's tag; null for days and weeks.
  final GlucoseContext? context;

  /// True when the line does not join this point to the one before.
  final bool startsSegment;
}

/// Readings more than this far apart are not joined.
const kTrendMaxReadingGap = Duration(days: 2);

double _v(GlucoseReading r, GlucoseUnit u) => r.glucose.inUnit(u).toDouble();

/// The points for [inWindow] (oldest first, from [readingsIn]).
List<TrendPoint> trendPoints(
  List<GlucoseReading> inWindow,
  TrendGrain g,
  GlucoseUnit unit,
) {
  if (g == TrendGrain.reading) {
    final out = <TrendPoint>[];
    DateTime? prev;
    for (final r in inWindow) {
      final t = r.takenAt.utc;
      out.add(
        TrendPoint(
          x: r.takenAt.wall,
          value: _v(r, unit),
          count: 1,
          context: r.context,
          startsSegment:
              prev == null || t.difference(prev) > kTrendMaxReadingGap,
        ),
      );
      prev = t;
    }
    return out;
  }

  final step = g == TrendGrain.day ? 1 : 7;
  DateTime bucketOf(GlucoseReading r) {
    final d = r.takenAt.wallDate;
    return g == TrendGrain.day
        ? d
        : d.subtract(Duration(days: d.weekday - DateTime.monday));
  }

  final buckets = <DateTime, List<double>>{};
  for (final r in inWindow) {
    (buckets[bucketOf(r)] ??= []).add(_v(r, unit));
  }
  final keys = buckets.keys.toList()..sort();
  final out = <TrendPoint>[];
  DateTime? prev;
  for (final k in keys) {
    final vs = buckets[k]!;
    var lo = vs.first;
    var hi = vs.first;
    var sum = 0.0;
    for (final v in vs) {
      sum += v;
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    out.add(
      TrendPoint(
        x: k,
        value: sum / vs.length,
        low: lo,
        high: hi,
        count: vs.length,
        startsSegment: prev == null || k.difference(prev).inDays > step,
      ),
    );
    prev = k;
  }
  return out;
}

/// Where [x] (a wall time or date) sits on the chart: days from
/// [firstDay], never below 0 (a week bucket's Monday can fall before the
/// window starts).
double trendChartX(DateTime x, DateTime firstDay) {
  final d =
      DateTime.utc(
        x.year,
        x.month,
        x.day,
        x.hour,
        x.minute,
      ).difference(firstDay).inMinutes /
      Duration.minutesPerDay;
  return d < 0 ? 0 : d;
}

/// Summary of a window, values in the display unit.
class TrendStats {
  const TrendStats({
    required this.count,
    required this.average,
    required this.inRangePct,
    required this.tagAverages,
  });

  final int count;

  /// Rounded to display precision; null when [count] is 0.
  final num? average;

  /// Whole percent of readings in the target range; null without a range
  /// or readings.
  final int? inRangePct;

  /// Per-tag averages (display precision), in `GlucoseContext.values`
  /// order, only tags that occur.
  final Map<GlucoseContext, num> tagAverages;
}

/// [v] at display precision: mmol/L to 1 decimal, mg/dL whole.
num displayRound(num v, GlucoseUnit u) =>
    u == GlucoseUnit.mmoll ? (v * 10).round() / 10 : v.round();

TrendStats trendStats(
  List<GlucoseReading> inWindow,
  GlucoseRange? range,
  GlucoseUnit unit,
) {
  if (inWindow.isEmpty) {
    return const TrendStats(
      count: 0,
      average: null,
      inRangePct: null,
      tagAverages: {},
    );
  }
  var sum = 0.0;
  var inRange = 0;
  final byTag = <GlucoseContext, List<double>>{};
  for (final r in inWindow) {
    final v = _v(r, unit);
    sum += v;
    if (bandFor(r.glucose, range) == GlucoseBand.inRange) inRange++;
    final c = r.context;
    if (c != null) (byTag[c] ??= []).add(v);
  }
  return TrendStats(
    count: inWindow.length,
    average: displayRound(sum / inWindow.length, unit),
    inRangePct: range == null
        ? null
        : (inRange * 100 / inWindow.length).round(),
    tagAverages: {
      for (final c in GlucoseContext.values)
        if (byTag[c] case final vs?)
          c: displayRound(vs.reduce((a, b) => a + b) / vs.length, unit),
    },
  );
}

/// The change between two shown values (already at display precision);
/// null when either is missing.
num? shownChange(num? current, num? previous, GlucoseUnit unit) {
  if (current == null || previous == null) return null;
  return displayRound(
    displayRound(current, unit) - displayRound(previous, unit),
    unit,
  );
}
