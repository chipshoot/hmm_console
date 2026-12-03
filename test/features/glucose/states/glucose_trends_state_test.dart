import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/contract/glucose_errors.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/states/glucose_list_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_trends_state.dart';

import '../support/fake_glucose_repository.dart';

class _Range extends GlucoseRangeNotifier {
  @override
  GlucoseRange? build() => null;
  void put(GlucoseRange? r) => state = r;
}

class _Unit extends GlucoseDisplayUnitNotifier {
  @override
  GlucoseUnit build() => GlucoseUnit.mmoll;
  void put(GlucoseUnit u) => state = u;
}

var _n = 0;

GlucoseReading _r(DateTime wall, num v) => GlucoseReading(
  id: 'r${_n++}',
  takenAt: OffsetDateTime(wall, Duration.zero),
  glucose: GlucoseValue(v, GlucoseUnit.mmoll),
);

ProviderContainer _container(FakeGlucoseRepository repo) {
  final c = ProviderContainer(
    overrides: [
      glucoseRepositoryProvider.overrideWithValue(repo),
      glucoseClockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 10)),
      glucoseRangeProvider.overrideWith(_Range.new),
      glucoseDisplayUnitProvider.overrideWith(_Unit.new),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<GlucoseTrendsData> _read(ProviderContainer c, TrendPeriod p) async {
  final sub = c.listen(glucoseTrendsProvider(p), (_, _) {});
  addTearDown(sub.close);
  return c.read(glucoseTrendsProvider(p).future);
}

void main() {
  test('month: stats for the last 30 days and the 30 before', () async {
    final c = _container(
      FakeGlucoseRepository([
        _r(DateTime.utc(2026, 11, 20, 8), 6.0),
        _r(DateTime.utc(2026, 10, 20, 8), 8.0),
      ]),
    );
    final d = await _read(c, TrendPeriod.month);
    expect(d.period, TrendPeriod.month);
    expect(d.window.lastDay, DateTime.utc(2026, 12, 3));
    expect(d.stats.count, 1);
    expect(d.stats.average, 6.0);
    expect(d.previous!.average, 8.0);
    expect(d.grain, TrendGrain.reading);
    expect(d.points, hasLength(1));
    expect(d.isEmpty, isFalse);
  });

  test('all: starts at the first reading and has no previous', () async {
    final c = _container(
      FakeGlucoseRepository([
        _r(DateTime.utc(2025, 3, 1, 8), 6.0),
        _r(DateTime.utc(2026, 12, 1, 8), 7.0),
      ]),
    );
    final d = await _read(c, TrendPeriod.all);
    expect(d.window.firstDay, DateTime.utc(2025, 3, 1));
    expect(d.previous, isNull);
    expect(d.stats.count, 2);
    expect(d.grain, TrendGrain.week); // 641 days
  });

  test('re-reads when readings change', () async {
    final repo = FakeGlucoseRepository([_r(DateTime.utc(2026, 12, 1, 8), 6.0)]);
    final c = _container(repo);
    expect((await _read(c, TrendPeriod.week)).stats.count, 1);
    await repo.saveReading(_r(DateTime.utc(2026, 12, 2, 8), 7.0));
    await pumpEventQueue();
    final d = await c.read(glucoseTrendsProvider(TrendPeriod.week).future);
    expect(d.stats.count, 2);
  });

  test('recomputes when the display unit or range changes', () async {
    final c = _container(
      FakeGlucoseRepository([_r(DateTime.utc(2026, 12, 1, 8), 6.0)]),
    );
    final first = await _read(c, TrendPeriod.week);
    expect(first.stats.average, 6.0);
    expect(first.stats.inRangePct, isNull);

    (c.read(glucoseDisplayUnitProvider.notifier) as _Unit).put(
      GlucoseUnit.mgdl,
    );
    final mg = await c.read(glucoseTrendsProvider(TrendPeriod.week).future);
    expect(mg.stats.average, 108);
    expect(mg.unit, GlucoseUnit.mgdl);

    (c.read(glucoseRangeProvider.notifier) as _Range).put(
      const GlucoseRange(low: 4, high: 7, unit: GlucoseUnit.mmoll),
    );
    final ranged = await c.read(glucoseTrendsProvider(TrendPeriod.week).future);
    expect(ranged.stats.inRangePct, 100);
    expect(ranged.range, isNotNull);
  });

  test('cloud API mode fails with the repository error', () async {
    final c = ProviderContainer(
      overrides: [
        glucoseRepositoryProvider.overrideWith(
          (ref) => throw GlucoseCloudApiUnavailable(),
        ),
        glucoseClockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 10)),
        glucoseRangeProvider.overrideWith(_Range.new),
        glucoseDisplayUnitProvider.overrideWith(_Unit.new),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(glucoseTrendsProvider(TrendPeriod.week), (_, _) {});
    addTearDown(sub.close);
    await expectLater(
      c.read(glucoseTrendsProvider(TrendPeriod.week).future),
      throwsA(predicate((Object e) => isGlucoseCloudApiUnavailable(e))),
    );
  });
}
