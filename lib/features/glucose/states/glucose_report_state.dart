import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../contacts/states/contacts_state.dart';
import '../contract/i_glucose_repository.dart';
import '../domain/glucose_report.dart';
import '../domain/glucose_trends.dart';
import 'glucose_list_state.dart';
import 'glucose_providers.dart';
import 'glucose_settings_providers.dart';
import 'glucose_trends_state.dart';

/// The doctor report for one window, plus the chart data drawn on it.
class GlucoseReportData {
  const GlucoseReportData({required this.report, required this.chart});

  final GlucoseReport report;

  /// For `GlucoseTrendChart`; its period only picks the axis and grain.
  final GlucoseTrendsData chart;
}

class GlucoseReportNotifier extends AsyncNotifier<GlucoseReportData> {
  GlucoseReportNotifier(this.window);

  final TrendWindow window;
  int _generation = 0;
  bool _reloading = false;
  bool _reloadAgain = false;

  @override
  Future<GlucoseReportData> build() async {
    final repo = ref.watch(glucoseRepositoryProvider);
    ref.watch(glucoseRangeProvider);
    ref.watch(glucoseDisplayUnitProvider);
    ref.watch(selfContactProvider);
    // changes() never emits its current snapshot, so this cannot loop.
    final sub = repo.changes().listen(
      (_) => unawaited(_reload()),
      onError: (Object e) =>
          debugPrint('glucoseReport: changes failed (${e.runtimeType})'),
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

  Future<GlucoseReportData> _load(IGlucoseRepository repo) async {
    final range = ref.read(glucoseRangeProvider);
    final unit = ref.read(glucoseDisplayUnitProvider);
    // Wall dates can sit a day either side of the UTC instant.
    const pad = Duration(days: 1);
    final fetched = await repo.readingsBetween(
      window.firstDay.subtract(pad),
      window.lastDay.add(const Duration(days: 1)).add(pad),
    );
    final self = ref.read(selfContactProvider);
    final report = buildGlucoseReport(
      readings: fetched,
      window: window,
      range: range,
      unit: unit,
      patientName: self?.displayName,
      patientEnglishName: self?.englishName,
      preparedAt: ref.read(glucoseClockProvider)(),
    );
    final period = reportChartPeriod(window.days);
    final current = readingsIn(fetched, window);
    final grain = trendGrain(period, current.length, window.days);
    return GlucoseReportData(
      report: report,
      chart: GlucoseTrendsData(
        period: period,
        window: window,
        grain: grain,
        points: trendPoints(current, grain, unit),
        stats: report.stats,
        previous: null,
        unit: unit,
        range: range,
      ),
    );
  }
}

/// The report for a window (keyed by value, so the same days share one).
final glucoseReportProvider = AsyncNotifierProvider.autoDispose
    .family<GlucoseReportNotifier, GlucoseReportData, TrendWindow>(
      GlucoseReportNotifier.new,
    );
