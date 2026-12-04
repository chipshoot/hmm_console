import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/repository_providers.dart';
import '../../../../core/notes/note_state.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/help/undoable_action.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../data/general_catalog.dart';
import '../../data/models/hmm_note.dart';
import '../../query/note_results.dart';
import '../../rendering/note_display.dart';
import '../../states/attached_notes_state.dart';
import '../../states/mutate_note_state.dart';
import 'note_row.dart';

/// Reusable "Notes" section for any parent note (an entity or a subsystem
/// anchor). Lists attached General notes and offers Add / Attach existing /
/// Detach. Drop it on any host screen with the parent's note id.
class AttachedNotesSection extends ConsumerWidget {
  const AttachedNotesSection({
    super.key,
    required this.parentId,
    this.title = 'Notes',
    this.showAdd = true,
    this.richRows = false,
  });

  final int parentId;
  final String title;

  /// The owning screen may offer its own add action, in which case the
  /// section must not duplicate it.
  final bool showAdd;

  /// Rows like the Notes list's Rich view: preview text and the note's
  /// photo, so a host can show a note's pictures without listing them again.
  final bool richRows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(attachedNotesProvider(parentId));
    final registry = ref.watch(noteDisplayRegistryProvider);
    final catalogNames = ref.watch(noteCatalogNamesProvider).value ?? const {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(title,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              HmmIconButton(
                tooltip: l.notesAttachExistingTooltip,
                icon: Icons.attach_file,
                onPressed: () => _attachExisting(context, ref),
              ),
              if (showAdd)
                HmmIconButton(
                  tooltip: l.notesAddTooltip,
                  icon: Icons.add,
                  onPressed: () async {
                    await context.push('/notes/new?parent=$parentId');
                    ref.invalidate(attachedNotesProvider(parentId));
                  },
                ),
            ],
          ),
        ),
        async.when(
          loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(
              padding: const EdgeInsets.all(16), child: Text(l.notesGenericFailure('$e'))),
          data: (notes) => notes.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(16), child: Text(l.notesEmpty))
              : Column(
                  children: [
                    for (final n in notes)
                      richRows
                          ? Row(
                              children: [
                                Expanded(
                                  child: NoteRow(
                                    hit: NoteHit(
                                      note: n,
                                      title: registry.title(
                                          n, catalogNames[n.catalogId], l),
                                      state: NoteState.none(n.uuid),
                                    ),
                                    density: NoteRowDensity.rich,
                                    domainKey: null,
                                    catalogName: catalogNames[n.catalogId],
                                    parentTitle: null,
                                    tags: const [],
                                    date: n.effectiveNoteDate,
                                    now: DateTime.now(),
                                    onTap: () => _open(context, ref, n),
                                  ),
                                ),
                                _detachButton(context, ref, l, n),
                              ],
                            )
                          : ListTile(
                              title: Text(
                                  registry.title(
                                      n, catalogNames[n.catalogId], l),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              onTap: () => _open(context, ref, n),
                              trailing: _detachButton(context, ref, l, n),
                            ),
                  ],
                ),
        ),
      ],
    );
  }

  void _open(BuildContext context, WidgetRef ref, HmmNote n) {
    final registry = ref.read(noteDisplayRegistryProvider);
    final catalogNames = ref.read(noteCatalogNamesProvider).value ?? const {};
    if (!registry.open(context, n, catalogNames[n.catalogId])) {
      context.push('/notes/${n.id}');
    }
  }

  Widget _detachButton(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    HmmNote n,
  ) =>
      HmmIconButton(
        tooltip: l.notesDetachTooltip,
        icon: Icons.link_off,
        onPressed: () {
          // The Undo snackbar outlives this screen, so it holds the
          // container, not this widget's ref.
          final mutate = ref.read(mutateNoteProvider);
          final container = ProviderScope.containerOf(context, listen: false);
          showUndoableAction(
            context,
            busyKey: ('detach', n.id),
            run: () => mutate.detachNote(n.id),
            undo: () => mutate.setParent(n.id, parentId),
            done: l.undoNoteDetached,
            failed: l.undoNoteDetachFailed,
            undone: l.undoNoteRestored,
            undoFailed: l.undoNoteRestoreFailed,
            onChanged: () =>
                container.invalidate(attachedNotesProvider(parentId)),
          );
        },
      );

  Future<void> _attachExisting(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final registry = ref.read(noteDisplayRegistryProvider);
    final general = await ref.read(generalCatalogProvider.future);
    final candidates = await ref
        .read(hmmNoteRepositoryProvider)
        .getUnattachedNotes(general.id);
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<HmmNote>(
      context: context,
      builder: (_) => SafeArea(
        child: candidates.isEmpty
            ? Padding(
                padding: EdgeInsets.all(24),
                child: Text(l.notesNoUnattached))
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final n in candidates)
                    ListTile(
                      title: Text(registry.title(n, general.name, l)),
                      onTap: () => Navigator.of(context).pop(n),
                    ),
                ],
              ),
      ),
    );
    if (picked == null) return;
    await ref.read(mutateNoteProvider).attachExisting(picked.id, parentId);
    ref.invalidate(attachedNotesProvider(parentId));
  }
}
