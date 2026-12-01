import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../activity/states/activity_kinds_provider.dart';
import '../../../activity/states/last_activity.dart';
import '../../../glucose/states/glucose_settings_providers.dart';
import '../../../glucose/states/last_glucose_reading.dart';

/// A built-in health log the hub can show as a tile. New log types (blood
/// pressure, weight…) add an entry here once they exist.
class HealthLogDef {
  const HealthLogDef({
    required this.id,
    required this.icon,
    required this.color,
    required this.title,
    required this.route,
    required this.addRoute,
    required this.latest,
  });

  final String id;
  final IconData icon;
  final Color color;
  final String Function(AppLocalizations) title;
  final String route;
  final String addRoute;

  /// The latest entry: value and unit, then when; "No entries" when none.
  final WidgetBuilder latest;
}

/// The logs that exist, in their default order.
const healthLogIds = ['glucose', 'activity'];

final List<HealthLogDef> healthLogDefs = [
  HealthLogDef(
    id: 'glucose',
    icon: Icons.water_drop_outlined,
    color: const Color(0xFFE0457B),
    title: (l) => l.glucoseTitle,
    route: '/glucose',
    addRoute: '/glucose/new',
    latest: (_) => const _LatestGlucose(),
  ),
  HealthLogDef(
    id: 'activity',
    icon: Icons.directions_walk,
    color: const Color(0xFF2F9E5B),
    title: (l) => l.dashboardActivityTitle,
    route: '/activity?area=health',
    addRoute: '/activity/new',
    latest: (_) => const _LatestActivity(),
  ),
];

HealthLogDef? healthLogById(String id) =>
    healthLogDefs.where((d) => d.id == id).firstOrNull;

/// The shown log ids: [saved] in its order, without ids this build doesn't
/// know; null (never edited) shows every log.
List<String> shownHealthLogs(List<String>? saved) => saved == null
    ? List.of(healthLogIds)
    : [
        for (final id in saved)
          if (healthLogIds.contains(id)) id,
      ];

String _when(BuildContext context, DateTime t) {
  final now = DateTime.now();
  final today = DateUtils.isSameDay(t, now);
  return today ? DateFormat.jm().format(t) : DateFormat.MMMd().format(t);
}

class _Latest extends StatelessWidget {
  const _Latest({required this.value, required this.unit, required this.when});
  final String value;
  final String unit;
  final String when;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: ' $unit', style: theme.textTheme.bodySmall),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(when, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _NoEntries extends StatelessWidget {
  const _NoEntries();
  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).healthLogsNoEntries,
    style: Theme.of(context).textTheme.bodySmall,
  );
}

class _LatestGlucose extends ConsumerWidget {
  const _LatestGlucose();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(lastGlucoseReadingProvider).value;
    if (r == null) return const _NoEntries();
    final unit = ref.watch(glucoseDisplayUnitProvider);
    return _Latest(
      value: r.glucose.display(unit),
      unit: unit.wire,
      when: _when(context, r.takenAt.wall),
    );
  }
}

class _LatestActivity extends ConsumerWidget {
  const _LatestActivity();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = switch (ref.watch(lastActivityProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (a == null) return const _NoEntries();
    final l = AppLocalizations.of(context);
    final kind = ref.watch(activityKindRegistryProvider).byId(a.kind);
    return _Latest(
      value: '${a.durationMinutes}',
      unit: l.healthLogsMinutes(kind?.label(l) ?? a.kind),
      when: _when(context, a.start.wall),
    );
  }
}
