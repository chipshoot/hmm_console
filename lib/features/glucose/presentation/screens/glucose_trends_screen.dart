import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/wide_layout.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../contract/glucose_errors.dart';
import '../../domain/glucose_trends.dart';
import '../../states/glucose_trends_state.dart';
import '../widgets/glucose_cloud_api_message.dart';
import '../widgets/glucose_trend_widgets.dart';

/// A chart of readings over a chosen period with the target band, and a
/// summary compared with the period before.
class GlucoseTrendsScreen extends ConsumerStatefulWidget {
  const GlucoseTrendsScreen({super.key});

  @override
  ConsumerState<GlucoseTrendsScreen> createState() =>
      _GlucoseTrendsScreenState();
}

class _GlucoseTrendsScreenState extends ConsumerState<GlucoseTrendsScreen> {
  TrendPeriod _period = TrendPeriod.month;

  bool get _isApple {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
  }

  String _periodLabel(TrendPeriod p, AppLocalizations l) => switch (p) {
    TrendPeriod.week => l.glucoseTrendsPeriodWeek,
    TrendPeriod.month => l.glucoseTrendsPeriodMonth,
    TrendPeriod.quarter => l.glucoseTrendsPeriodQuarter,
    TrendPeriod.year => l.glucoseTrendsPeriodYear,
    TrendPeriod.all => l.glucoseTrendsPeriodAll,
  };

  Widget _periodPicker(AppLocalizations l) {
    Widget label(TrendPeriod p) =>
        Text(_periodLabel(p, l), key: Key('glucose-trends-period-${p.name}'));
    void pick(TrendPeriod? p) {
      if (p != null && p != _period) setState(() => _period = p);
    }

    if (_isApple) {
      return CupertinoSlidingSegmentedControl<TrendPeriod>(
        groupValue: _period,
        onValueChanged: pick,
        children: {for (final p in TrendPeriod.values) p: label(p)},
      );
    }
    return SegmentedButton<TrendPeriod>(
      segments: [
        for (final p in TrendPeriod.values)
          ButtonSegment(value: p, label: label(p)),
      ],
      selected: {_period},
      showSelectedIcon: false,
      onSelectionChanged: (s) => pick(s.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(glucoseTrendsProvider(_period));

    Widget content;
    if (async.hasValue) {
      content = GlucoseTrendView(data: async.requireValue);
    } else if (async.hasError) {
      if (isGlucoseCloudApiUnavailable(async.error!)) {
        return Scaffold(
          appBar: _appBar(l),
          body: const GlucoseCloudApiMessage(),
        );
      }
      // Type only: the error text can quote stored data.
      debugPrint('Glucose trends failed to load (${async.error.runtimeType})');
      content = Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l.glucoseLoadFailed, textAlign: TextAlign.center),
      );
    } else {
      content = const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    return Scaffold(
      appBar: _appBar(l),
      body: WideColumn(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Center(child: _periodPicker(l)),
              const SizedBox(height: 16),
              content,
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(AppLocalizations l) => AppBar(
    title: Text(l.glucoseTrendsTitle),
    actions: const [HelpButton(helpId: HelpId.glucoseTrends)],
  );
}
