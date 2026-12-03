import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_report.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/states/glucose_list_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_report_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_trends_state.dart';

import '../support/fake_glucose_repository.dart';

class _Range extends GlucoseRangeNotifier {
  @override
  GlucoseRange? build() =>
      const GlucoseRange(low: 4.0, high: 7.0, unit: GlucoseUnit.mmoll);
}

class _Unit extends GlucoseDisplayUnitNotifier {
  @override
  GlucoseUnit build() => GlucoseUnit.mmoll;
}

var _n = 0;

GlucoseReading _r(DateTime wall, num v, {GlucoseContext? context}) =>
    GlucoseReading(
      id: 'r${_n++}',
      takenAt: OffsetDateTime(wall, Duration.zero),
      glucose: GlucoseValue(v, GlucoseUnit.mmoll),
      context: context,
    );

final _today = DateTime(2026, 12, 3, 10);
final _w30 = reportPresetWindow(GlucoseReportPreset.month, _today);

ProviderContainer _container(FakeGlucoseRepository repo, {Contact? self}) {
  final c = ProviderContainer(
    overrides: [
      glucoseRepositoryProvider.overrideWithValue(repo),
      glucoseClockProvider.overrideWithValue(() => _today),
      glucoseRangeProvider.overrideWith(_Range.new),
      glucoseDisplayUnitProvider.overrideWith(_Unit.new),
      selfContactProvider.overrideWithValue(self),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<GlucoseReportData> _read(ProviderContainer c, TrendWindow w) async {
  final sub = c.listen(glucoseReportProvider(w), (_, _) {});
  addTearDown(sub.close);
  return c.read(glucoseReportProvider(w).future);
}

final _three = [
  _r(DateTime.utc(2026, 11, 20, 8), 5.4, context: GlucoseContext.fasting),
  _r(DateTime.utc(2026, 11, 28, 13), 8.6, context: GlucoseContext.afterMeal),
  _r(DateTime.utc(2026, 12, 2, 7), 6.1, context: GlucoseContext.fasting),
  _r(DateTime.utc(2026, 9, 1, 7), 9.9), // outside the window
];

void main() {
  test('builds the report and chart for the window', () async {
    final c = _container(FakeGlucoseRepository(_three));
    final d = await _read(c, _w30);
    expect(d.report.stats.count, 3);
    expect(d.report.window, _w30);
    expect(d.chart.period, TrendPeriod.month);
    expect(d.chart.points, isNotEmpty);
    expect(d.chart.previous, isNull);
    expect(d.report.preparedAt, _today);
  });

  test('matches Trends for the same 30 days', () async {
    final c = _container(FakeGlucoseRepository(_three));
    final d = await _read(c, _w30);
    final sub = c.listen(glucoseTrendsProvider(TrendPeriod.month), (_, _) {});
    addTearDown(sub.close);
    final t = await c.read(glucoseTrendsProvider(TrendPeriod.month).future);
    expect(t.window, _w30);
    expect(d.report.stats.average, t.stats.average);
    expect(d.report.stats.inRangePct, t.stats.inRangePct);
    expect(d.report.stats.tagAverages, t.stats.tagAverages);
  });

  test('name from the me contact, or null', () async {
    final me = Contact(
      id: 'me',
      contactType: ContactType.person,
      firstName: 'Alex',
      lastName: 'Chen',
      isSelf: true,
    );
    final named = await _read(
      _container(FakeGlucoseRepository(_three), self: me),
      _w30,
    );
    expect(named.report.patientName, me.displayName);
    expect(named.report.patientName, isNotEmpty);
    final nobody = await _read(_container(FakeGlucoseRepository(_three)), _w30);
    expect(nobody.report.patientName, isNull);
  });

  test('carries the me contact English name', () async {
    final me = Contact(
      id: 'me',
      contactType: ContactType.person,
      firstName: '明',
      lastName: '陈',
      englishName: 'Alex Chen',
      isSelf: true,
    );
    final d = await _read(
      _container(FakeGlucoseRepository(_three), self: me),
      _w30,
    );
    expect(d.report.patientName, '陈明');
    expect(d.report.patientEnglishName, 'Alex Chen');
  });

  test('reloads when a reading is added', () async {
    final repo = FakeGlucoseRepository(_three);
    final c = _container(repo);
    final before = await _read(c, _w30);
    expect(before.report.stats.count, 3);
    await repo.saveReading(_r(DateTime.utc(2026, 12, 3, 8), 5.0));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final after = await c.read(glucoseReportProvider(_w30).future);
    expect(after.report.stats.count, 4);
  });
}
