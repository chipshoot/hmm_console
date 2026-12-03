import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../notes/data/subsystem_anchor.dart';
import '../../../notes/presentation/widgets/attached_notes_section.dart';
import '../../../notes/states/attached_notes_state.dart';

/// Notes about health in general (attached to the Health anchor), such as a
/// change of family doctor. Notes for one case live on the case screen.
class HealthNotesScreen extends ConsumerWidget {
  const HealthNotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final anchor = ref.watch(healthAnchorProvider);
    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: l.healthNotesTitle,
      actions: const [HelpButton(helpId: HelpId.healthNotes)],
      child: anchor.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (e, _) => Center(child: Text(l.notesGenericFailure('$e'))),
        data: (a) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: FilledButton.icon(
                key: const Key('health-notes-new'),
                icon: const Icon(Icons.add),
                label: Text(l.healthNotesNew),
                onPressed: () async {
                  await context.push('/notes/new?parent=${a.id}');
                  ref.invalidate(attachedNotesProvider(a.id));
                },
              ),
            ),
            AttachedNotesSection(
              parentId: a.id,
              title: l.healthNotesTitle,
              showAdd: false,
            ),
          ],
        ),
      ),
    );
  }
}
