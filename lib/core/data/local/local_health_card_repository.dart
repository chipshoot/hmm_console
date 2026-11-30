import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/health/data/health_card_codec.dart';
import '../../../features/health/data/i_health_card_repository.dart';
import '../../../features/health/domain/health_card.dart';
import '../../../features/notes/data/models/hmm_note.dart';
import '../attachments/attachment_ref.dart';
import '../hmm_note_input.dart';
import 'local_hmm_note_repository.dart';
import 'local_note_catalog_repository.dart';

const healthCardCatalogName = 'Hmm.HealthMan.HealthCard';

/// Subject of the single health card note.
const kHealthCardSubject = 'HealthCard:self';

/// Drift-backed health card: one note, same rules as the driver's licence.
class LocalHealthCardRepository implements IHealthCardRepository {
  LocalHealthCardRepository(this._notes, this._catalogs);

  final IHmmNoteRepository _notes;
  final INoteCatalogRepository _catalogs;

  static const _pageSize = 100;

  String _serialize(HealthCard c) => jsonEncode({
    'note': {
      'content': {'HealthCard': HealthCardCodec.toMap(c)},
    },
  });

  NoteAttachments _attachmentsFor(HealthCard c) {
    final images = <AttachmentRef>[
      if (c.frontImage != null) c.frontImage!,
      if (c.backImage != null) c.backImage!,
    ];
    return images.isEmpty
        ? NoteAttachments.empty
        : NoteAttachments(images: images);
  }

  HealthCard? _deserialize(HmmNote? note) {
    final content = note?.content;
    if (content == null) return null;
    try {
      final data =
          (jsonDecode(content) as Map)['note']?['content']?['HealthCard'];
      if (data is Map) {
        return HealthCardCodec.fromMap(
          data.cast<String, dynamic>(),
          note!.effectiveAttachments,
        );
      }
      return null;
    } catch (e) {
      debugPrint(
        'LocalHealthCardRepository: note ${note!.id}/${note.uuid} has '
        'unreadable health card JSON (${e.runtimeType}); treated as absent.',
      );
      return null;
    }
  }

  Future<int> _catalogId() async =>
      (await _catalogs.getOrCreateCatalog(healthCardCatalogName, '{}')).id;

  Future<HmmNote?> _note() async {
    final catalogId = await _catalogId();
    HmmNote? best;
    var page = 1;
    while (true) {
      final res = await _notes.getNotes(
        catalogId: catalogId,
        page: page,
        pageSize: _pageSize,
      );
      for (final n in res.items) {
        if (n.subject != kHealthCardSubject) continue;
        if (best == null || _newer(n, best)) best = n;
      }
      if (res.items.isEmpty || page >= res.meta.totalPages) return best;
      page++;
    }
  }

  // Two devices can each create a card note before they sync; the most
  // recently modified wins, then the larger uuid, so every device agrees.
  DateTime _stamp(HmmNote n) => n.lastModifiedDate ?? n.createDate;
  bool _newer(HmmNote a, HmmNote b) {
    final c = _stamp(a).compareTo(_stamp(b));
    return c > 0 || (c == 0 && a.uuid.compareTo(b.uuid) > 0);
  }

  @override
  Future<HealthCard?> getCard() async => _deserialize(await _note());

  @override
  Future<int?> noteId() async => (await _note())?.id;

  @override
  Future<String?> noteUuid() async => (await _note())?.uuid;

  @override
  Future<HealthCard> saveCard(HealthCard card) async {
    final existing = await _note();
    // Attachments go on both paths, so a replaced or removed photo never
    // lingers on the note.
    if (existing == null) {
      await _notes.createNote(
        HmmNoteCreate(
          subject: kHealthCardSubject,
          catalogId: await _catalogId(),
          content: _serialize(card),
          attachments: _attachmentsFor(card),
        ),
      );
    } else {
      await _notes.updateNote(
        existing.id,
        HmmNoteUpdate(
          subject: kHealthCardSubject,
          content: _serialize(card),
          attachments: _attachmentsFor(card),
        ),
      );
    }
    return card;
  }
}

final localHealthCardRepositoryProvider = Provider<IHealthCardRepository>(
  (ref) => LocalHealthCardRepository(
    ref.watch(localHmmNoteRepositoryProvider),
    ref.watch(localNoteCatalogRepositoryProvider),
  ),
);
