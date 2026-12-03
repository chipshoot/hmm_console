import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repository_providers.dart';
import '../data/general_catalog.dart';
import '../data/models/hmm_note.dart';

/// Ticks on every change to the Notes table, whichever feature or sync
/// wrote it. One shared subscription for every attached-notes list.
final notesChangedProvider = StreamProvider.autoDispose<int>((ref) {
  var n = 0;
  return ref.watch(hmmNoteRepositoryProvider).watchNotes().map((_) => n++);
});

/// General notes attached to a given parent note (an entity or a subsystem
/// anchor). The list the AttachedNotesSection renders.
///
/// Re-reads on every Notes table change ([notesChangedProvider]): a hub
/// stays alive under note detail, so a note moved or deleted there must
/// update its counts without leaving the screen.
final attachedNotesProvider = FutureProvider.autoDispose
    .family<List<HmmNote>, int>((ref, parentId) async {
      ref.watch(notesChangedProvider);
      final general = await ensureGeneralCatalog(ref);
      final page = await ref
          .read(hmmNoteRepositoryProvider)
          .getNotes(
            parentNoteId: parentId,
            catalogId: general.id,
            pageSize: 500,
          );
      return page.items;
    });
