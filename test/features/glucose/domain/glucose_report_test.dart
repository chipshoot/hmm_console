import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_report.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';

GlucoseReading _r(
  String id,
  DateTime wall,
  num v, {
  GlucoseUnit unit = GlucoseUnit.mmoll,
  GlucoseContext? context,
  bool draft = false,
  Duration offset = Duration.zero,
}) => GlucoseReading(
  id: id,
  takenAt: OffsetDateTime(wall.subtract(offset), offset),
  glucose: GlucoseValue(v, unit),
  context: context,
  draft: draft,
);

DateTime _d(int m, int d, [int h = 8, int min = 0]) =>
    DateTime.utc(2026, m, d, h, min);

const _mmol = GlucoseUnit.mmoll;
const _range = GlucoseRange(low: 4.0, high: 7.0, unit: _mmol);
final _today = DateTime(2026, 12, 3, 15);
final _w30 = TrendWindow(
  firstDay: DateTime.utc(2026, 11, 4),
  lastDay: DateTime.utc(2026, 12, 3),
);

GlucoseReport _build(
  List<GlucoseReading> rs, {
  GlucoseRange? range = _range,
  GlucoseUnit unit = _mmol,
  TrendWindow? window,
}) => buildGlucoseReport(
  readings: rs,
  window: window ?? _w30,
  range: range,
  unit: unit,
  preparedAt: _today,
);

void main() {
  test('presets end today and cover 14, 30 and 91 days', () {
    final m = reportPresetWindow(GlucoseReportPreset.month, _today);
    expect(m.firstDay, DateTime.utc(2026, 11, 4));
    expect(m.lastDay, DateTime.utc(2026, 12, 3));
    expect(m.days, 30);
    expect(reportPresetWindow(GlucoseReportPreset.twoWeeks, _today).days, 14);
    expect(reportPresetWindow(GlucoseReportPreset.quarter, _today).days, 91);
  });

  test('custom window clamps to today, swaps, and caps at 365 days', () {
    final future = customReportWindow(
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 20),
      DateTime(2026, 12, 3),
    );
    expect(future.lastDay, DateTime.utc(2026, 12, 3));
    expect(future.firstDay, DateTime.utc(2026, 12, 1));
    final swapped = customReportWindow(
      DateTime(2026, 11, 20),
      DateTime(2026, 11, 10),
      _today,
    );
    expect(swapped.firstDay, DateTime.utc(2026, 11, 10));
    expect(swapped.lastDay, DateTime.utc(2026, 11, 20));
    final long = customReportWindow(
      DateTime(2024, 1, 1),
      DateTime(2026, 12, 3),
      _today,
    );
    expect(long.days, 365);
    expect(long.lastDay, DateTime.utc(2026, 12, 3));
  });

  test('TrendWindow equality', () {
    final a = TrendWindow(
      firstDay: DateTime.utc(2026, 11, 4),
      lastDay: DateTime.utc(2026, 12, 3),
    );
    expect(a, _w30);
    expect(a.hashCode, _w30.hashCode);
    expect(
      a ==
          TrendWindow(firstDay: a.firstDay, lastDay: DateTime.utc(2026, 12, 2)),
      isFalse,
    );
  });

  test('report numbers equal trendStats', () {
    final rs = [
      _r('a', _d(11, 20), 5.1, context: GlucoseContext.fasting),
      _r('b', _d(11, 21), 7.9, context: GlucoseContext.afterMeal),
      _r('c', _d(11, 22), 6.3, context: GlucoseContext.fasting),
      _r('d', _d(11, 25), 3.8),
      _r('e', _d(12, 1), 9.4, context: GlucoseContext.afterMeal),
      _r('f', _d(12, 2), 5.5, context: GlucoseContext.bedtime),
    ];
    final report = _build(rs);
    final expected = trendStats(readingsIn(rs, _w30), _range, _mmol);
    expect(report.stats.count, 6);
    expect(report.stats.average, expected.average);
    expect(report.stats.inRangePct, expected.inRangePct);
    expect(report.stats.tagAverages, expected.tagAverages);
  });

  test('lowest, highest, band and tag counts', () {
    final report = _build([
      _r('a', _d(11, 20), 3.9, context: GlucoseContext.fasting),
      _r('b', _d(11, 21), 5.0, context: GlucoseContext.fasting),
      _r('c', _d(11, 22), 6.0, context: GlucoseContext.afterMeal),
      _r('d', _d(11, 23), 8.2),
    ]);
    expect(report.lowest, 3.9);
    expect(report.highest, 8.2);
    expect(report.bandCounts, {
      GlucoseBand.below: 1,
      GlucoseBand.inRange: 2,
      GlucoseBand.above: 1,
    });
    expect(report.tagCounts, {
      GlucoseContext.fasting: 2,
      GlucoseContext.afterMeal: 1,
    });
    expect(report.tagCounts.keys.toList(), [
      GlucoseContext.fasting,
      GlucoseContext.afterMeal,
    ]);
  });

  test('drafts are left out; rows newest first with firstOfDay', () {
    final report = _build([
      _r('dec2early', _d(12, 2, 7), 5.0),
      _r('dec3', _d(12, 3, 7), 5.5),
      _r('dec2late', _d(12, 2, 20), 6.0),
      _r('draft', _d(12, 3, 9), 6.6, draft: true),
    ]);
    expect(report.rows.map((r) => r.id).toList(), [
      'dec3',
      'dec2late',
      'dec2early',
    ]);
    expect(report.rows.map((r) => r.firstOfDay).toList(), [true, true, false]);
    expect(report.stats.count, 3);
  });

  test('no range: no band counts, rows have null band', () {
    final report = _build([
      _r('a', _d(11, 20), 3.9),
      _r('b', _d(11, 21), 9.0),
    ], range: null);
    expect(report.bandCounts, isEmpty);
    expect(report.stats.inRangePct, isNull);
    expect(report.rows.every((r) => r.band == null), isTrue);
    expect(report.range, isNull);
  });

  test('mg/dL rounds lowest and highest to whole numbers', () {
    final report = _build(
      [
        _r('a', _d(11, 20), 101.6, unit: GlucoseUnit.mgdl),
        _r('b', _d(11, 21), 140.2, unit: GlucoseUnit.mgdl),
      ],
      unit: GlucoseUnit.mgdl,
      range: null,
    );
    expect(report.lowest, 102);
    expect(report.highest, 140);
  });

  test('a reading late in the local evening belongs to its local day', () {
    final late = _r(
      'late',
      _d(11, 30, 23, 30),
      6.0,
      offset: const Duration(hours: -5),
    );
    final dec = _build(
      [late],
      window: TrendWindow(
        firstDay: DateTime.utc(2026, 12, 1),
        lastDay: DateTime.utc(2026, 12, 3),
      ),
    );
    expect(dec.isEmpty, isTrue);
    final nov30 = _build(
      [late],
      window: TrendWindow(
        firstDay: DateTime.utc(2026, 11, 30),
        lastDay: DateTime.utc(2026, 11, 30),
      ),
    );
    expect(nov30.rows.map((r) => r.id), ['late']);
  });

  test('empty window: isEmpty and no rows', () {
    final report = _build(const []);
    expect(report.isEmpty, isTrue);
    expect(report.rows, isEmpty);
    expect(report.lowest, isNull);
    expect(report.highest, isNull);
  });

  test('reportChartPeriod', () {
    expect(reportChartPeriod(14), TrendPeriod.week);
    expect(reportChartPeriod(30), TrendPeriod.month);
    expect(reportChartPeriod(91), TrendPeriod.quarter);
    expect(reportChartPeriod(365), TrendPeriod.year);
  });

  test('name follows the report language', () {
    GlucoseReport named(String? native, String? english) => buildGlucoseReport(
      readings: const [],
      window: _w30,
      range: _range,
      unit: _mmol,
      patientName: native,
      patientEnglishName: english,
      preparedAt: _today,
    );
    final both = named('陈明', 'Alex Chen');
    expect(both.patientNameFor('en'), 'Alex Chen');
    expect(both.patientNameFor('zh'), '陈明');
    expect(named('陈明', null).patientNameFor('en'), '陈明');
    expect(named('陈明', '  ').patientNameFor('en'), '陈明');
    expect(named(null, 'Alex Chen').patientNameFor('zh'), 'Alex Chen');
    expect(named('', 'Alex Chen').patientNameFor('zh'), 'Alex Chen');
    expect(named(null, null).patientNameFor('en'), isNull);
    expect(named('', null).patientNameFor('zh'), isNull);
  });

  test('caseReadingsWindow', () {
    expect(caseReadingsWindow(DateTime(2026, 11, 1), null, _today), isNull);
    expect(caseReadingsWindow(null, DateTime(2026, 11, 1), _today), isNull);
    final nov = caseReadingsWindow(
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
      _today,
    )!;
    expect(nov.days, 30);
    expect(nov.firstDay, DateTime.utc(2026, 11, 1));
    final future = caseReadingsWindow(
      DateTime(2026, 11, 20),
      DateTime(2027, 1, 10),
      _today,
    )!;
    expect(future.lastDay, DateTime.utc(2026, 12, 3));
    final long = caseReadingsWindow(DateTime(2024, 1, 1), _today, _today)!;
    expect(long.days, 365);
  });

  test('reportWindowFromQuery', () {
    final w = reportWindowFromQuery({
      'from': '2026-11-01',
      'to': '2026-11-30',
    }, _today)!;
    expect(w.days, 30);
    expect(w.firstDay, DateTime.utc(2026, 11, 1));
    expect(
      reportWindowFromQuery({'from': 'bad', 'to': '2026-11-30'}, _today),
      isNull,
    );
    expect(reportWindowFromQuery({'from': '2026-11-01'}, _today), isNull);
    expect(
      reportWindowFromQuery({'from': '2026-02-31', 'to': '2026-11-30'}, _today),
      isNull,
    );
    expect(reportWindowFromQuery({}, _today), isNull);
  });

  test('reportQuery round-trips', () {
    expect(reportQuery(_w30), 'from=2026-11-04&to=2026-12-03');
    final q = Uri.splitQueryString(reportQuery(_w30));
    expect(reportWindowFromQuery(q, _today), _w30);
  });
}
