import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/settings/settings_controller.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../logs/health_log_registry.dart';
import '../screens/edit_health_logs_sheet.dart';

/// The hub's Logs section: a header with Edit, then a tile per shown log
/// (latest value, when, and a quick "+"), and "+ Add a log" when some are
/// hidden.
class HealthLogsSection extends ConsumerWidget {
  const HealthLogsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final shown = shownHealthLogs(ref.watch(healthHubLogsProvider));
    final anyHidden = healthLogIds.any((id) => !shown.contains(id));
    void edit() => showEditHealthLogsSheet(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.healthLogsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                key: const Key('health-logs-edit'),
                onPressed: edit,
                child: Text(l.healthLogsEditButton),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 560 ? 3 : 2;
              const gap = 8.0;
              final w = (c.maxWidth - gap * (columns - 1)) / columns;
              // One height for every tile, whatever it shows ("No entries" or
              // a value and a time); it grows with the system text size.
              final h =
                  _tileHeight * MediaQuery.textScalerOf(context).scale(14) / 14;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final id in shown)
                    if (healthLogById(id) case final def?)
                      SizedBox(
                        width: w,
                        height: h,
                        child: _Tile(def: def),
                      ),
                  if (anyHidden)
                    SizedBox(
                      width: w,
                      height: h,
                      child: _AddTile(onTap: edit, label: l.healthLogsAdd),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The log tile height at the default text size.
const _tileHeight = 132.0;

class _Tile extends StatelessWidget {
  const _Tile({required this.def});
  final HealthLogDef def;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = def.title(l);
    return Card(
      key: Key('health-log-${def.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(def.route),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: def.color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(def.icon, size: 16, color: Colors.white),
                  ),
                  const Spacer(),
                  HmmIconButton(
                    key: Key('health-log-add-${def.id}'),
                    icon: Icons.add,
                    tooltip: l.healthLogsAddEntry(title),
                    onPressed: () => context.push(def.addRoute),
                  ),
                ],
              ),
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              def.latest(context),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap, required this.label});
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: const Key('health-logs-add-tile'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Text(
          '+ $label',
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
