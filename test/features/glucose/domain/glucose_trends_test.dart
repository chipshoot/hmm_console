import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';

var _n = 0;

GlucoseReading _r(
  DateTime wall,
  num v, {
  GlucoseUnit unit = GlucoseUnit.mmoll,
  GlucoseContext? context,
  bool draft = false,
  Duration offset = Duration.zero,
}) => GlucoseReading(
  id: 'r${_n++}',
  takenAt: OffsetDateTime(wall.subtract(offset), offset),
  glucose: GlucoseValue(v, unit),
  context: context,
  draft: draft,
);

DateTime _d(int m, int d, [int h = 8]) => DateTime.utc(2026, m, d, h);

const _mmol = GlucoseUnit.mmoll;
const _mgdl = GlucoseUnit.mgdl;

void main() {
  test('windows end today and previous is the same length before', () {
    final today = DateTime.utc(2026, 12, 3);
    final w = trendWindow(TrendPeriod.week, today);
    expect(w.firstDay, DateTime.utc(2026, 11, 27));
    expect(w.lastDay, today);
    expect(w.days, 7);
    final p = previousWindow(TrendPeriod.week, w)!;
    expect(p.firstDay, DateTime.utc(2026, 11, 20));
    expect(p.lastDay, DateTime.utc(2026, 11, 26));
    expect(
      trendWindow(TrendPeriod.month, today).firstDay,
      DateTime.utc(2026, 11, 4),
    );
    final all = trendWindow(
      TrendPeriod.all,
      today,
      firstReadingDay: DateTime.utc(2025, 1, 10),
    );
    expect(all.firstDay, DateTime.utc(2025, 1, 10));
    expect(all.lastDay, today);
    expect(previousWindow(TrendPeriod.all, all), isNull);
  });

  test('readings belong to their wall date', () {
    // 23:30 at -05:00 on Nov 27 = 04:30 UTC on Nov 28.
    final r = _r(
      DateTime.utc(2026, 11, 27, 23, 30),
      6,
      offset: const Duration(hours: -5),
    );
    expect(r.takenAt.utc, DateTime.utc(2026, 11, 28, 4, 30));
    final upTo27 = trendWindow(TrendPeriod.week, DateTime.utc(2026, 11, 27));
    expect(readingsIn([r], upTo27), [r]);
    final from28 = TrendWindow(
      firstDay: DateTime.utc(2026, 11, 28),
      lastDay: DateTime.utc(2026, 12, 4),
    );
    expect(readingsIn([r], from28), isEmpty);
  });

  test('drafts are left out', () {
    final w = trendWindow(TrendPeriod.week, DateTime.utc(2026, 11, 7));
    final rs = [_r(_d(11, 5), 6), _r(_d(11, 6), 9, draft: true)];
    final inW = readingsIn(rs, w);
    expect(inW, hasLength(1));
    expect(trendStats(inW, null, _mmol).count, 1);
  });

  test('readings come out oldest first', () {
    final w = trendWindow(TrendPeriod.week, DateTime.utc(2026, 11, 7));
    final a = _r(_d(11, 6), 6);
    final b = _r(_d(11, 5), 7);
    expect(readingsIn([a, b], w), [b, a]);
  });

  test('grain rules', () {
    expect(trendGrain(TrendPeriod.week, 300, 7), TrendGrain.reading);
    expect(trendGrain(TrendPeriod.week, 301, 7), TrendGrain.day);
    expect(trendGrain(TrendPeriod.month, 20, 30), TrendGrain.reading);
    expect(trendGrain(TrendPeriod.quarter, 10, 91), TrendGrain.day);
    expect(trendGrain(TrendPeriod.year, 10, 365), TrendGrain.day);
    expect(trendGrain(TrendPeriod.all, 10, 400), TrendGrain.day);
    expect(trendGrain(TrendPeriod.all, 10, 401), TrendGrain.week);
  });

  test('reading grain breaks after a gap over 2 days', () {
    final pts = trendPoints(
      [
        _r(_d(11, 1), 6.2, context: GlucoseContext.fasting),
        _r(_d(11, 3), 6.2),
        _r(_d(11, 6), 6.2),
      ],
      TrendGrain.reading,
      _mgdl,
    );
    expect(pts.map((p) => p.startsSegment), [true, false, true]);
    expect(pts.first.value, closeTo(111.7, 0.1));
    expect(pts.first.context, GlucoseContext.fasting);
    expect(pts.first.x, _d(11, 1));
    expect(pts.first.low, isNull);
  });

  test('daily points average with low and high, missing day breaks', () {
    final pts = trendPoints(
      [
        _r(_d(11, 1, 7), 5.0),
        _r(_d(11, 1, 19), 7.0),
        _r(_d(11, 2), 6.0),
        _r(_d(11, 4), 8.0),
      ],
      TrendGrain.day,
      _mmol,
    );
    expect(pts, hasLength(3));
    expect(pts[0].x, DateTime.utc(2026, 11, 1));
    expect(pts[0].value, closeTo(6.0, 1e-9));
    expect(pts[0].low, 5.0);
    expect(pts[0].high, 7.0);
    expect(pts[0].count, 2);
    expect(pts[0].startsSegment, isTrue);
    expect(pts[1].value, closeTo(6.0, 1e-9));
    expect(pts[1].count, 1);
    expect(pts[1].startsSegment, isFalse);
    expect(pts[2].value, closeTo(8.0, 1e-9));
    expect(pts[2].startsSegment, isTrue);
    expect(pts[0].context, isNull);
  });

  test('weekly points start on Monday', () {
    final pts = trendPoints(
      [_r(_d(11, 4), 5.0), _r(_d(11, 8), 7.0)], // Wed, Sun
      TrendGrain.week,
      _mmol,
    );
    expect(pts, hasLength(1));
    expect(pts.single.x, DateTime.utc(2026, 11, 2));
    expect(pts.single.count, 2);
    expect(pts.single.low, 5.0);
    expect(pts.single.high, 7.0);
  });

  test('a missing week breaks the weekly line', () {
    final pts = trendPoints(
      [_r(_d(11, 2), 5.0), _r(_d(11, 9), 6.0), _r(_d(11, 23), 7.0)],
      TrendGrain.week,
      _mmol,
    );
    expect(pts.map((p) => p.startsSegment), [true, false, true]);
  });

  test('stats', () {
    final s = trendStats(
      [
        _r(_d(11, 1), 5.0, context: GlucoseContext.fasting),
        _r(_d(11, 2), 7.0, context: GlucoseContext.fasting),
        _r(_d(11, 2, 13), 9.0, context: GlucoseContext.afterMeal),
        _r(_d(11, 3), 3.0),
      ],
      const GlucoseRange(low: 4, high: 7, unit: _mmol),
      _mmol,
    );
    expect(s.count, 4);
    expect(s.average, 6.0);
    expect(s.inRangePct, 50);
    expect(s.tagAverages.keys, [
      GlucoseContext.fasting,
      GlucoseContext.afterMeal,
    ]);
    expect(s.tagAverages[GlucoseContext.fasting], 6.0);
    expect(s.tagAverages[GlucoseContext.afterMeal], 9.0);
  });

  test('in range agrees with bandFor across units', () {
    const range = GlucoseRange(low: 4.0, high: 7.0, unit: _mmol);
    final r = _r(_d(11, 1), 72.062352, unit: _mgdl);
    expect(bandFor(r.glucose, range), GlucoseBand.inRange);
    final s = trendStats([r], range, _mgdl);
    expect(s.inRangePct, 100);
    expect(s.average, 72);
  });

  test('averages are rounded to display precision', () {
    final s = trendStats(
      [_r(_d(11, 1), 6.0), _r(_d(11, 2), 6.25)],
      null,
      _mmol,
    );
    expect(s.average, closeTo(6.1, 1e-9));
  });

  test('no range: inRangePct null; no readings: average null, count 0', () {
    expect(trendStats([_r(_d(11, 1), 6)], null, _mmol).inRangePct, isNull);
    final empty = trendStats(
      const [],
      const GlucoseRange(low: 4, high: 7, unit: _mmol),
      _mmol,
    );
    expect(empty.count, 0);
    expect(empty.average, isNull);
    expect(empty.inRangePct, isNull);
    expect(empty.tagAverages, isEmpty);
  });

  test('shown change uses displayed values', () {
    expect(shownChange(6.8, 6.4, _mmol), closeTo(0.4, 1e-9));
    expect(shownChange(6.4, 6.8, _mmol), closeTo(-0.4, 1e-9));
    expect(shownChange(6.8, null, _mmol), isNull);
    expect(shownChange(null, 6.4, _mmol), isNull);
    expect(shownChange(120, 120, _mgdl), 0);
    expect(shownChange(72, 61, _mgdl), 11);
  });

  test('chart x counts days from the window start, never before it', () {
    final first = DateTime.utc(2025, 3, 5); // a Wednesday
    expect(trendChartX(DateTime.utc(2025, 3, 6, 12), first), 1.5);
    // A week bucket starts on Monday 2025-03-03, before the window.
    expect(trendChartX(DateTime.utc(2025, 3, 3), first), 0);
  });
}
