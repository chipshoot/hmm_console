import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../contract/i_glucose_repository.dart';
import '../domain/glucose_range.dart';
import '../domain/glucose_reading.dart';
import '../domain/glucose_trends.dart';
import '../domain/glucose_units.dart';
import 'glucose_list_state.dart';
import 'glucose_providers.dart';
import 'glucose_settings_providers.dart';

/// What the trends screen shows for one period.
class GlucoseTrendsData {
  const GlucoseTrendsData({
    required this.period,
    required this.window,
    required this.grain,
    required this.points,
    required this.stats,
    required this.previous,
    required this.unit,
    required this.range,
  });

  final TrendPeriod period;
  final TrendWindow window;
  final TrendGrain grain;
  final List<TrendPoint> points;
  final TrendStats stats;

  /// The period just before; null for [TrendPeriod.all].
  final TrendStats? previous;

  final GlucoseUnit unit;
  final GlucoseRange? range;

  bool get isEmpty => stats.count == 0;
}

/// Readings of one period and the one before, as points and stats.
/// Re-reads on every repository change and recomputes when the display
/// unit or target range changes. In cloud API mode the build fails with
/// the repository's error (`isGlucoseCloudApiUnavailable`).
class GlucoseTrendsNotifier extends AsyncNotifier<GlucoseTrendsData> {
  GlucoseTrendsNotifier(this.period);

  final TrendPeriod period;
  int _generation = 0;
  bool _reloading = false;
  bool _reloadAgain = false;

  @override
  Future<GlucoseTrendsData> build() async {
    final repo = ref.watch(glucoseRepositoryProvider);
    ref.watch(glucoseRangeProvider);
    ref.watch(glucoseDisplayUnitProvider);
    // changes() never emits its current snapshot, so this cannot loop.
    final sub = repo.changes().listen(
      (_) => unawaited(_reload()),
      onError: (Object e) =>
          debugPrint('glucoseTrends: changes failed (${e.runtimeType})'),
    );
    ref.onDispose(sub.cancel);
    final gen = ++_generation;
    final data = await _load(repo);
    if (gen != _generation) return state.value ?? data;
    return data;
  }

  /// A burst of changes (an import) costs at most two reads.
  Future<void> _reload() async {
    if (_reloading) {
      _reloadAgain = true;
      return;
    }
    _reloading = true;
    try {
      do {
        _reloadAgain = false;
        if (!ref.mounted) return;
        final repo = ref.read(glucoseRepositoryProvider);
        final gen = ++_generation;
        final next = await AsyncValue.guard(() => _load(repo));
        if (!ref.mounted) return;
        if (gen == _generation) state = next;
      } while (_reloadAgain);
    } finally {
      _reloading = false;
    }
  }

  Future<GlucoseTrendsData> _load(IGlucoseRepository repo) async {
    final now = ref.read(glucoseClockProvider)();
    final range = ref.read(glucoseRangeProvider);
    final unit = ref.read(glucoseDisplayUnitProvider);
    final today = DateTime.utc(now.year, now.month, now.day);
    // Wall dates can sit a day either side of the UTC instant.
    const pad = Duration(days: 1);

    if (period == TrendPeriod.all) {
      final all = await repo.readingsBetween(
        DateTime.utc(2000),
        now.toUtc().add(pad),
      );
      DateTime? first;
      for (final r in all) {
        if (r.draft) continue;
        final d = r.takenAt.wallDate;
        if (first == null || d.isBefore(first)) first = d;
      }
      final window = trendWindow(period, today, firstReadingDay: first);
      return _data(readingsIn(all, window), null, window, unit, range);
    }

    final window = trendWindow(period, today);
    final prev = previousWindow(period, window)!;
    final fetched = await repo.readingsBetween(
      prev.firstDay.subtract(pad),
      window.lastDay.add(const Duration(days: 1)).add(pad),
    );
    return _data(
      readingsIn(fetched, window),
      readingsIn(fetched, prev),
      window,
      unit,
      range,
    );
  }

  GlucoseTrendsData _data(
    List<GlucoseReading> current,
    List<GlucoseReading>? previous,
    TrendWindow window,
    GlucoseUnit unit,
    GlucoseRange? range,
  ) {
    final grain = trendGrain(period, current.length, window.days);
    return GlucoseTrendsData(
      period: period,
      window: window,
      grain: grain,
      points: trendPoints(current, grain, unit),
      stats: trendStats(current, range, unit),
      previous: previous == null ? null : trendStats(previous, range, unit),
      unit: unit,
      range: range,
    );
  }
}

final glucoseTrendsProvider = AsyncNotifierProvider.autoDispose
    .family<GlucoseTrendsNotifier, GlucoseTrendsData, TrendPeriod>(
      GlucoseTrendsNotifier.new,
    );
