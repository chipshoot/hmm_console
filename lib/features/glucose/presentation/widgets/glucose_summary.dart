import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/route_names.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/glucose_trends.dart';
import '../../domain/glucose_units.dart';
import '../../states/glucose_trends_state.dart';
import 'glucose_trend_widgets.dart';

String _num(num v, GlucoseUnit u) =>
    u == GlucoseUnit.mmoll ? v.toStringAsFixed(1) : v.round().toString();

String _arrow(num? c, String amount, AppLocalizations l) {
  if (c == null) return '';
  if (c == 0) return l.glucoseTrendsNoChange;
  return '${c > 0 ? '▲' : '▼'} $amount';
}

void _openTrends(BuildContext context) =>
    context.pushNamed(RouterNames.glucoseTrends.name);

/// Three tiles above the wide glucose table (iPad portrait): the 7-day
/// average and time in range, each with its change, and a way to Trends.
class GlucoseSummaryTiles extends ConsumerWidget {
  const GlucoseSummaryTiles({super.key = const Key('glucose-summary-tiles')});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = ref.watch(glucoseTrendsProvider(TrendPeriod.week)).value;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    String avg = '—', avgDelta = '', pct = '—', pctDelta = '';
    if (d != null && !d.isEmpty) {
      final s = d.stats;
      final p = d.previous;
      avg = '${_num(s.average!, d.unit)} ${d.unit.wire}';
      final c = shownChange(s.average, p?.average, d.unit);
      avgDelta = _arrow(c, c == null ? '' : _num(c.abs(), d.unit), l);
      if (d.range != null) {
        pct = '${s.inRangePct} %';
        final cp = p?.inRangePct == null || s.inRangePct == null
            ? null
            : s.inRangePct! - p!.inRangePct!;
        pctDelta = _arrow(cp, cp == null ? '' : '${cp.abs()} %', l);
      }
    }

    Widget tile({required Widget child, VoidCallback? onTap, Key? key}) =>
        Expanded(
          child: Card(
            key: key,
            margin: EdgeInsets.zero,
            elevation: 0,
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: .5,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(12), child: child),
            ),
          ),
        );

    Widget stat(String label, String value, String delta) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: muted),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (delta.isNotEmpty) Text(delta, style: muted),
      ],
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          tile(child: stat(l.glucoseSummaryAverage(7), avg, avgDelta)),
          tile(child: stat(l.glucoseTrendsInRange, pct, pctDelta)),
          tile(
            key: const Key('glucose-summary-open-trends'),
            onTap: () => _openTrends(context),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.glucoseTrendsOpen,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The summary beside the wide glucose table (iPad landscape): a period
/// switch, the chart and the numbers from Trends, and a way to Trends.
class GlucoseSummaryPanel extends ConsumerStatefulWidget {
  const GlucoseSummaryPanel({super.key = const Key('glucose-summary-panel')});

  @override
  ConsumerState<GlucoseSummaryPanel> createState() =>
      _GlucoseSummaryPanelState();
}

class _GlucoseSummaryPanelState extends ConsumerState<GlucoseSummaryPanel> {
  static const _periods = [
    TrendPeriod.week,
    TrendPeriod.month,
    TrendPeriod.quarter,
  ];
  TrendPeriod _period = TrendPeriod.week;

  String _label(TrendPeriod p, AppLocalizations l) => switch (p) {
    TrendPeriod.week => l.glucoseTrendsPeriodWeek,
    TrendPeriod.month => l.glucoseTrendsPeriodMonth,
    TrendPeriod.quarter => l.glucoseTrendsPeriodQuarter,
    TrendPeriod.year => l.glucoseTrendsPeriodYear,
    TrendPeriod.all => l.glucoseTrendsPeriodAll,
  };

  Widget _picker(AppLocalizations l) {
    Widget label(TrendPeriod p) =>
        Text(_label(p, l), key: Key('glucose-summary-period-${p.name}'));
    void pick(TrendPeriod? p) {
      if (p != null && p != _period) setState(() => _period = p);
    }

    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return CupertinoSlidingSegmentedControl<TrendPeriod>(
        groupValue: _period,
        onValueChanged: pick,
        children: {for (final p in _periods) p: label(p)},
      );
    }
    return SegmentedButton<TrendPeriod>(
      segments: [
        for (final p in _periods) ButtonSegment(value: p, label: label(p)),
      ],
      selected: {_period},
      showSelectedIcon: false,
      onSelectionChanged: (s) => pick(s.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(glucoseTrendsProvider(_period));
    final data = async.value;
    return Card(
      margin: const EdgeInsets.only(top: 12, bottom: 24),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: _picker(l)),
            const SizedBox(height: 16),
            if (data != null)
              GlucoseTrendView(data: data, chartHeight: 160)
            else if (async.hasError)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l.glucoseLoadFailed,
                  key: const Key('glucose-summary-failed'),
                  textAlign: TextAlign.center,
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator.adaptive()),
              ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('glucose-summary-trends-link'),
                onPressed: () => _openTrends(context),
                child: Text('${l.glucoseTrendsOpen} ›'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
