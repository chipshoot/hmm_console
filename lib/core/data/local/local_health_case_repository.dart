import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/health/data/health_case_codec.dart';
import '../../../features/health/data/i_health_case_repository.dart';
import '../../../features/health/domain/health_case.dart';
import '../../../features/notes/data/models/hmm_note.dart';
import '../hmm_note_input.dart';
import 'local_hmm_note_repository.dart';
import 'local_note_catalog_repository.dart';

const healthCaseCatalogName = 'Hmm.HealthMan.Case';

/// Drift-backed health cases: one note per case in [healthCaseCatalogName],
/// attached to the Health anchor.
class LocalHealthCaseRepository implements IHealthCaseRepository {
  LocalHealthCaseRepository(this._notes, this._catalogs);

  final IHmmNoteRepository _notes;
  final INoteCatalogRepository _catalogs;

  static const _pageSize = 200;

  Future<int> _catalogId() async =>
      (await _catalogs.getOrCreateCatalog(healthCaseCatalogName, '{}')).id;

  HealthCase _fromNote(HmmNote n) => HealthCaseCodec.fromNote(
    id: n.id,
    subject: n.subject,
    content: n.content,
  );

  Future<List<HmmNote>> _all({
    int? catalogId,
    int? parentNoteId,
    bool includeDeleted = false,
  }) async {
    final out = <HmmNote>[];
    var page = 1;
    while (true) {
      final res = await _notes.getNotes(
        catalogId: catalogId,
        parentNoteId: parentNoteId,
        page: page,
        pageSize: _pageSize,
        includeDeleted: includeDeleted,
      );
      out.addAll(res.items);
      if (res.items.isEmpty || page >= res.meta.totalPages) return out;
      page++;
    }
  }

  @override
  Future<List<HealthCase>> listCases() async {
    final cases = (await _all(
      catalogId: await _catalogId(),
    )).map(_fromNote).toList();
    cases.sort((a, b) {
      final da = a.date, db = b.date;
      if (da != null && db != null && da != db) return db.compareTo(da);
      if (da == null && db != null) return 1;
      if (da != null && db == null) return -1;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return cases;
  }

  @override
  Future<HealthCase?> getCase(int id) async {
    final n = await _notes.getNoteById(id);
    if (n == null || n.isDeleted || n.catalogId != await _catalogId()) {
      return null;
    }
    return _fromNote(n);
  }

  @override
  Future<HealthCase> createCase(HealthCase c, {required int anchorId}) async {
    final n = await _notes.createNote(
      HmmNoteCreate(
        subject: c.title,
        catalogId: await _catalogId(),
        content: HealthCaseCodec.encode(c),
        parentNoteId: anchorId,
      ),
    );
    return _fromNote(n);
  }

  @override
  Future<HealthCase> updateCase(HealthCase c) async {
    final n = await _notes.updateNote(
      c.id!,
      HmmNoteUpdate(subject: c.title, content: HealthCaseCodec.encode(c)),
    );
    return _fromNote(n);
  }

  @override
  Future<void> deleteCase(int id, {required int moveNotesTo}) async {
    // Notes in Recently Deleted move too, so restoring one later puts it
    // under Health rather than under a case that no longer exists.
    for (final child in await _all(parentNoteId: id, includeDeleted: true)) {
      await _notes.setParentNote(child.id, moveNotesTo);
    }
    await _notes.deleteNote(id);
  }
}

final localHealthCaseRepositoryProvider = Provider<IHealthCaseRepository>(
  (ref) => LocalHealthCaseRepository(
    ref.watch(localHmmNoteRepositoryProvider),
    ref.watch(localNoteCatalogRepositoryProvider),
  ),
);
