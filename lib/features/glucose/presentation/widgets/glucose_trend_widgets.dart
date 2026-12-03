import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/navigation/route_names.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/glucose_reading.dart';
import '../../domain/glucose_trends.dart';
import '../../domain/glucose_units.dart';
import '../../states/glucose_trends_state.dart';
import 'glucose_row.dart';

String _num(num v, GlucoseUnit u) =>
    u == GlucoseUnit.mmoll ? v.toStringAsFixed(1) : v.round().toString();

String _withUnit(num v, GlucoseUnit u) => '${_num(v, u)} ${u.wire}';

/// Header, chart and summary for one period of [data]. [chartHeight]
/// null: 360 on wide screens, else 240.
class GlucoseTrendView extends StatelessWidget {
  const GlucoseTrendView({super.key, required this.data, this.chartHeight});

  final GlucoseTrendsData data;
  final double? chartHeight;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final locale = Localizations.localeOf(context).toString();
    final d = data;

    final header = Row(
      children: [
        Expanded(
          child: Text(
            d.period == TrendPeriod.all
                ? l.glucoseTrendsAllSince(
                    DateFormat.yMMMd(locale).format(d.window.firstDay),
                  )
                : l.glucoseTrendsLastDays(d.window.days),
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (d.previous != null)
          Text(l.glucoseTrendsVsPrevious(d.window.days), style: muted),
      ],
    );

    if (d.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 48),
          Center(child: Text(l.glucoseTrendsEmpty, style: muted)),
        ],
      );
    }

    final tall = MediaQuery.sizeOf(context).width >= 720;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 12),
        Semantics(
          label: l.glucoseTrendsChartLabel(
            d.period == TrendPeriod.all
                ? l.glucoseTrendsPeriodAll
                : l.glucoseTrendsLastDays(d.window.days),
            d.stats.count,
            _withUnit(d.stats.average!, d.unit),
          ),
          child: SizedBox(
            key: const Key('glucose-trends-chart'),
            height: chartHeight ?? (tall ? 360 : 240),
            child: ExcludeSemantics(child: GlucoseTrendChart(data: d)),
          ),
        ),
        const SizedBox(height: 16),
        GlucoseTrendSummary(data: d),
      ],
    );
  }
}

/// Average, in range, tag averages and count, with changes against the
/// previous period.
class GlucoseTrendSummary extends StatelessWidget {
  const GlucoseTrendSummary({super.key, required this.data});

  final GlucoseTrendsData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final d = data;
    final s = d.stats;
    final p = d.previous;
    final compare = p != null;

    String change(num? cur, num? prev, {bool pct = false}) {
      final c = pct
          ? (cur == null || prev == null ? null : cur - prev)
          : shownChange(cur, prev, d.unit);
      if (c == null) return '—';
      if (c == 0) return l.glucoseTrendsNoChange;
      final amount = pct ? '${c.abs().round()} %' : _num(c.abs(), d.unit);
      return '${c > 0 ? '▲' : '▼'} $amount';
    }

    Widget row(String key, Widget label, String value, {String? delta}) =>
        Padding(
          key: Key('glucose-trends-change-$key'),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: label),
              Text(value, style: theme.textTheme.bodyLarge),
              if (compare)
                SizedBox(
                  width: 96,
                  child: Text(
                    delta ?? '',
                    textAlign: TextAlign.end,
                    style: muted,
                  ),
                ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(
          'average',
          Text(l.glucoseTrendsAverage),
          _withUnit(s.average!, d.unit),
          delta: change(s.average, p?.average),
        ),
        if (d.range == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('glucose-trends-set-range'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => context.pushNamed(RouterNames.glucoseRange.name),
              child: Text(l.glucoseTrendsSetRange),
            ),
          )
        else
          row(
            'inRange',
            Text(l.glucoseTrendsInRange),
            '${s.inRangePct} %',
            delta: change(s.inRangePct, p?.inRangePct, pct: true),
          ),
        for (final e in s.tagAverages.entries)
          row(
            'tag-${e.key.wire}',
            Text(
              l.glucoseTrendsTagAverage(glucoseContextLabel(e.key, l)),
              style: TextStyle(
                color: glucoseTagColor(e.key),
                fontWeight: FontWeight.w600,
              ),
            ),
            _num(e.value, d.unit),
            delta: change(e.value, p?.tagAverages[e.key]),
          ),
        row('readings', Text(l.glucoseTrendsReadings), '${s.count}'),
      ],
    );
  }
}

/// The line chart for [data].
class GlucoseTrendChart extends StatelessWidget {
  const GlucoseTrendChart({
    super.key,
    required this.data,
    this.interactive = true,
  });

  final GlucoseTrendsData data;

  /// False on the read-only report: no touch, no tooltips.
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final d = data;
    final unit = d.unit;
    final byReading = d.grain == TrendGrain.reading;
    final lineColor = scheme.primary;

    // Null spots break the line; [pointAt] lines up with the main spots.
    final main = <FlSpot>[];
    final lows = <FlSpot>[];
    final highs = <FlSpot>[];
    final pointAt = <TrendPoint?>[];
    for (final p in d.points) {
      if (p.startsSegment && main.isNotEmpty) {
        main.add(FlSpot.nullSpot);
        lows.add(FlSpot.nullSpot);
        highs.add(FlSpot.nullSpot);
        pointAt.add(null);
      }
      final x = trendChartX(p.x, d.window.firstDay);
      main.add(FlSpot(x, p.value));
      lows.add(FlSpot(x, p.low ?? p.value));
      highs.add(FlSpot(x, p.high ?? p.value));
      pointAt.add(p);
    }

    final maxX = math.max(d.window.days.toDouble(), 1.0);
    final values = <double>[
      for (final p in d.points) ...[p.low ?? p.value, p.high ?? p.value],
    ];
    double? bandLow;
    double? bandHigh;
    if (d.range case final r?) {
      bandLow = GlucoseValue(r.low, r.unit).inUnit(unit).toDouble();
      bandHigh = GlucoseValue(r.high, r.unit).inUnit(unit).toDouble();
      values.addAll([bandLow, bandHigh]);
    }
    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    final pad = math.max(
      (maxY - minY) * 0.1,
      unit == GlucoseUnit.mmoll ? 0.5 : 10.0,
    );
    minY = math.max(0, minY - pad);
    maxY = maxY + pad;

    LineChartBarData hidden(List<FlSpot> s) => LineChartBarData(
      spots: s,
      color: Colors.transparent,
      barWidth: 0,
      dotData: const FlDotData(show: false),
    );

    final bars = <LineChartBarData>[];
    final between = <BetweenBarsData>[];
    if (bandLow != null && bandHigh != null) {
      bars
        ..add(hidden([FlSpot(0, bandLow), FlSpot(maxX, bandLow)]))
        ..add(hidden([FlSpot(0, bandHigh), FlSpot(maxX, bandHigh)]));
      between.add(
        BetweenBarsData(
          fromIndex: 0,
          toIndex: 1,
          color: Colors.green.withValues(alpha: 0.12),
        ),
      );
    }
    if (!byReading) {
      final lowIndex = bars.length;
      bars
        ..add(hidden(lows))
        ..add(hidden(highs));
      between.add(
        BetweenBarsData(
          fromIndex: lowIndex,
          toIndex: lowIndex + 1,
          color: lineColor.withValues(alpha: 0.18),
        ),
      );
    }
    final mainIndex = bars.length;
    bars.add(
      LineChartBarData(
        spots: main,
        color: byReading ? scheme.outline : lineColor,
        barWidth: byReading ? 1 : 2,
        dotData: FlDotData(
          getDotPainter: (spot, _, _, index) {
            final p = index < pointAt.length ? pointAt[index] : null;
            final tag = p?.context;
            final c = !byReading
                ? lineColor
                : tag == null
                ? scheme.onSurface
                : glucoseTagColor(tag);
            return FlDotCirclePainter(
              radius: byReading ? 4 : 2.5,
              color: c,
              strokeWidth: 0,
            );
          },
        ),
      ),
    );

    final (interval, fmt) = switch (d.period) {
      TrendPeriod.week => (1.0, DateFormat.E(locale)),
      TrendPeriod.month => (7.0, DateFormat.Md(locale)),
      TrendPeriod.quarter => (14.0, DateFormat.Md(locale)),
      TrendPeriod.year => (61.0, DateFormat.MMM(locale)),
      TrendPeriod.all => (
        math.max(1.0, (maxX / 5).ceilToDouble()),
        maxX > 400 ? DateFormat.yMMM(locale) : DateFormat.MMMd(locale),
      ),
    };
    final small = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final timeFmt = DateFormat.MMMd(locale).add_jm();
    final dateFmt = DateFormat.yMMMd(locale);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        lineBarsData: bars,
        betweenBarsData: between,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: scheme.outlineVariant, strokeWidth: 0.5),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(_num(v, unit), style: small),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: interval,
              getTitlesWidget: (v, meta) {
                // The last day's label would sit on the edge; skip it.
                if (v >= maxX) return const SizedBox.shrink();
                final day = d.window.firstDay.add(Duration(days: v.round()));
                return SideTitleWidget(
                  meta: meta,
                  child: Text(fmt.format(day), style: small),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: interactive,
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItems: (spots) => [
              for (final s in spots)
                if (s.barIndex != mainIndex ||
                    s.spotIndex >= pointAt.length ||
                    pointAt[s.spotIndex] == null)
                  null
                else
                  LineTooltipItem(
                    _tip(pointAt[s.spotIndex]!, l, timeFmt, dateFmt),
                    TextStyle(color: scheme.onInverseSurface, fontSize: 12),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  String _tip(
    TrendPoint p,
    AppLocalizations l,
    DateFormat timeFmt,
    DateFormat dateFmt,
  ) {
    final unit = data.unit;
    if (data.grain == TrendGrain.reading) {
      final tag = p.context == null
          ? ''
          : ' · ${glucoseContextLabel(p.context!, l)}';
      return '${_withUnit(p.value, unit)}$tag\n${timeFmt.format(p.x)}';
    }
    final tip = l.glucoseTrendsDayTip(
      _withUnit(p.value, unit),
      _num(p.low!, unit),
      _num(p.high!, unit),
      p.count,
    );
    return '$tip\n${dateFmt.format(p.x)}';
  }
}
