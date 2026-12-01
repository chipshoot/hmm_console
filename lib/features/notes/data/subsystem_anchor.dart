import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/hmm_note_input.dart';
import '../../../core/data/local/database.dart';
import '../../../core/data/local/local_health_case_repository.dart';
import '../../../core/data/repository_providers.dart';
import 'models/hmm_note.dart';

/// Catalog marking subsystem anchor notes. Anchors are infrastructure notes a
/// General note can be attached to (parentNoteId) for subsystem-level surfacing.
const String kSubsystemAnchorCatalogName = 'Hmm.System.Subsystem';
const String _anchorSchema = '{"type":"subsystem"}';

/// Deterministic, stable, cross-device uuid for a subsystem's anchor note, so
/// the anchor is one shared record (sync dedups by uuid) and child notes
/// resolve to a single anchor everywhere.
String subsystemAnchorUuid(String key) => 'hmm-subsystem-$key';

Future<int> _ensureAnchorCatalogId(Ref ref) async {
  final repo = ref.read(noteCatalogRepositoryProvider);
  final existing = await repo.getCatalogByName(kSubsystemAnchorCatalogName);
  if (existing != null) return existing.id;
  final created = await repo.createCatalog(
    NoteCatalogsCompanion.insert(
      name: kSubsystemAnchorCatalogName,
      schema: _anchorSchema,
    ),
  );
  return created.id;
}

/// Ensure the anchor catalog + the anchor note for [key] exist (idempotent by
/// the deterministic uuid). Returns the anchor note.
///
/// [displayName] becomes the note's **persisted subject** and must stay an
/// English literal. It is synced, and an anchor created on a Chinese device
/// would otherwise carry a different subject from the same anchor created in
/// English. To show a translated name, map the subject through
/// `subsystemLabel()` in `presentation/catalog_labels.dart` at render time.
Future<HmmNote> ensureSubsystemAnchor(
  Ref ref, {
  required String key,
  required String displayName,
}) async {
  final noteRepo = ref.read(hmmNoteRepositoryProvider);
  final uuid = subsystemAnchorUuid(key);
  final existing = await noteRepo.getNoteByUuid(uuid);
  if (existing != null) return existing;
  final catalogId = await _ensureAnchorCatalogId(ref);
  return noteRepo.createNote(
    HmmNoteCreate(subject: displayName, catalogId: catalogId, uuid: uuid),
  );
}

/// The Automobile subsystem anchor (the reference subsystem). Future
/// subsystems add their own analogous provider.
final automobileAnchorProvider = FutureProvider<HmmNote>(
  (ref) =>
      ensureSubsystemAnchor(ref, key: 'automobile', displayName: 'Automobile'),
);

/// The Health subsystem anchor. Health notes attach to it (or to a health
/// case, itself attached here). The case catalog is ensured first: the Notes
/// list maps an anchor to a domain only when a catalog of that domain exists,
/// so without it a general health note would list under General until the
/// first health card or case.
final healthAnchorProvider = FutureProvider<HmmNote>((ref) async {
  await ref
      .read(noteCatalogRepositoryProvider)
      .getOrCreateCatalog(healthCaseCatalogName, '{}');
  return ensureSubsystemAnchor(ref, key: 'health', displayName: 'Health');
});

/// All subsystem anchor notes.
final subsystemAnchorsProvider = FutureProvider<List<HmmNote>>((ref) async {
  await ref.watch(automobileAnchorProvider.future);
  await ref.watch(healthAnchorProvider.future);
  final catalogRepo = ref.read(noteCatalogRepositoryProvider);
  final anchorCatalog = await catalogRepo.getCatalogByName(
    kSubsystemAnchorCatalogName,
  );
  if (anchorCatalog == null) return [];
  final page = await ref
      .read(hmmNoteRepositoryProvider)
      .getNotes(catalogId: anchorCatalog.id, pageSize: 200);
  return page.items;
});
