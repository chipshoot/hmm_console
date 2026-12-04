import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../glucose/contract/glucose_errors.dart';
import '../../../glucose/domain/glucose_report.dart';
import '../../../glucose/domain/glucose_units.dart';
import '../../../glucose/states/glucose_list_state.dart';
import '../../../glucose/states/glucose_providers.dart';
import '../../../glucose/states/glucose_report_state.dart';
import '../../domain/health_case.dart';

/// The case's glucose readings: its period's summary (the same numbers as
/// the doctor report for those days) and Open report. Without a period it
/// offers Set readings period. Hidden where glucose isn't available.
class HealthCaseReadingsCard extends ConsumerWidget {
  const HealthCaseReadingsCard({super.key, required this.healthCase});

  final HealthCase healthCase;

  /// Glucose has no store here (Cloud API mode) or it failed to open: the
  /// card steps aside so the rest of the case still shows.
  bool _unavailable(WidgetRef ref) {
    try {
      ref.watch(glucoseRepositoryProvider);
      return false;
    } catch (e) {
      if (!isGlucoseCloudApiUnavailable(e)) {
        // Type only: the error text can quote stored data.
        debugPrint('Case readings unavailable (${e.runtimeType})');
      }
      return true;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_unavailable(ref)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final c = healthCase;
    final today = ref.watch(glucoseClockProvider)();
    final window = caseReadingsWindow(c.readingsFrom, c.readingsTo, today);
    if (window == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('health-case-readings-set'),
          icon: const Icon(Icons.show_chart),
          label: Text(l.healthCaseReadingsSet),
          onPressed: () => context.push('/health/cases/${c.id}/edit'),
        ),
      );
    }
    final async = ref.watch(glucoseReportProvider(window));
    if (async.hasError && isGlucoseCloudApiUnavailable(async.error!)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final period = l.glucoseReportPeriodRange(
      DateFormat.MMMd(locale).format(window.firstDay),
      DateFormat.yMMMd(locale).format(window.lastDay),
      window.days,
    );
    final String stats;
    if (async.hasValue) {
      final r = async.requireValue.report;
      final s = r.stats;
      stats = r.isEmpty
          ? l.glucoseReportEmpty
          : [
              '${l.glucoseReportCount} ${s.count}',
              '${l.glucoseReportAverage} ${_num(s.average!, r.unit)} '
                  '${r.unit.wire}',
              if (s.inRangePct != null)
                '${l.glucoseReportInRange} ${s.inRangePct}%',
            ].join(' · ');
    } else if (async.hasError) {
      stats = l.glucoseLoadFailed;
    } else {
      stats = '…';
    }
    return Card(
      key: const Key('health-case-readings'),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.show_chart, size: 20),
                const SizedBox(width: 8),
                Text(
                  l.healthCaseReadingsTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(period, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 2),
            Text(stats, style: theme.textTheme.bodyMedium),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('health-case-readings-report'),
                onPressed: () =>
                    context.push('/glucose/report?${reportQuery(window)}'),
                child: Text(l.healthCaseReadingsOpenReport),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _num(num v, GlucoseUnit u) =>
    u == GlucoseUnit.mmoll ? v.toStringAsFixed(1) : v.round().toString();
