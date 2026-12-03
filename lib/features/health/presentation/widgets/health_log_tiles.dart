import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/settings/settings_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../logs/health_log_registry.dart';
import '../screens/edit_health_logs_sheet.dart';

/// The hub's Logs section: a header with Edit, then a tile per shown log
/// (latest value, when, and a quick "+"), and "+ Add a log" when some are
/// hidden. [wide] (the iPad hub's card) tints the tiles so they stand out on
/// the white card, and puts three to a row, a little shorter, where they fit.
class HealthLogsSection extends ConsumerWidget {
  const HealthLogsSection({super.key, this.wide = false});

  final bool wide;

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
              // The iPad card fits three from 440 pt (landscape); portrait keeps two.
              final columns = c.maxWidth >= (wide ? 440 : 560) ? 3 : 2;
              final compact = wide && columns == 3;
              const gap = 8.0;
              final w = (c.maxWidth - gap * (columns - 1)) / columns;
              // One height for every tile, whatever it shows ("No entries" or
              // a value and a time); it grows with the system text size.
              final h =
                  (compact ? _wideTileHeight : _tileHeight) *
                  MediaQuery.textScalerOf(context).scale(14) /
                  14;
              final scheme = Theme.of(context).colorScheme;
              final tint = wide
                  ? Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.07),
                      Theme.of(context)
                              .extension<AppColors>()
                              ?.secondaryGroupedBackground ??
                          scheme.surface,
                    )
                  : null;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final id in shown)
                    if (healthLogById(id) case final def?)
                      SizedBox(
                        width: w,
                        height: h,
                        child: _Tile(def: def, color: tint),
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

/// Three to a row on the iPad hub: a little shorter.
const _wideTileHeight = 120.0;

class _Tile extends StatelessWidget {
  const _Tile({required this.def, this.color});
  final HealthLogDef def;

  /// Null: the theme's card colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = def.title(l);
    return Card(
      key: Key('health-log-${def.id}'),
      margin: EdgeInsets.zero,
      color: color,
      elevation: color == null ? null : 0,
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
