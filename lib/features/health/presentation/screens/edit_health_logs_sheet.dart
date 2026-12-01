import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/settings/settings_controller.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../logs/health_log_registry.dart';

/// Opens Edit logs: show, hide and reorder the hub's logs (per device).
Future<void> showEditHealthLogsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const EditHealthLogsSheet(),
    );

class EditHealthLogsSheet extends ConsumerWidget {
  const EditHealthLogsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final shown = shownHealthLogs(ref.watch(healthHubLogsProvider));
    final hidden = [
      for (final id in healthLogIds)
        if (!shown.contains(id)) id,
    ];
    void save(List<String> next) =>
        ref.read(settingsProvider.notifier).setHealthHubLogs(next);

    Widget row(String id, {int? index}) {
      final def = healthLogById(id)!;
      return ListTile(
        key: ValueKey('health-logs-row-$id'),
        leading: index == null
            ? const SizedBox(width: 24)
            : ReorderableDragStartListener(
                key: Key('health-logs-handle-$id'),
                index: index,
                child: const Icon(Icons.drag_handle),
              ),
        title: Row(
          children: [
            Icon(def.icon, color: def.color, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(def.title(l))),
          ],
        ),
        trailing: Switch.adaptive(
          key: Key('health-logs-switch-$id'),
          value: shown.contains(id),
          onChanged: (on) => save(
            on
                ? [...shown, id]
                : [
                    for (final s in shown)
                      if (s != id) s,
                  ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.healthLogsEdit,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const HelpButton(helpId: HelpId.healthLogsEdit),
              ],
            ),
          ),
          label(l.healthLogsOnHub),
          ReorderableListView(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            onReorder: (from, to) {
              final next = [...shown];
              final id = next.removeAt(from);
              next.insert(to > from ? to - 1 : to, id);
              save(next);
            },
            children: [
              for (var i = 0; i < shown.length; i++) row(shown[i], index: i),
            ],
          ),
          if (hidden.isNotEmpty) ...[
            label(l.healthLogsMore),
            for (final id in hidden) row(id),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              l.healthLogsHiddenKeepData,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
