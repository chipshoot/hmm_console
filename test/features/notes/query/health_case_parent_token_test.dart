import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/pinyin_transcriber.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/query/note_query.dart';
import 'package:hmm_console/features/notes/query/note_query_engine.dart';
import 'package:hmm_console/features/notes/query/note_text_index.dart';
import 'package:hmm_console/features/notes/query/note_token_suggestions.dart';
import 'package:hmm_console/features/notes/states/notes_list_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _NoPinyin implements PinyinTranscriber {
  @override
  List<String> given(String text) => [text];
  @override
  List<String> family(String text) => [text];
}

const _general = 1;
const _case = 20;
const anchorId = 50;
const examId = 7;
const kneeId = 8;

HmmNote _n(int id, String subject, {int catalog = _general, int? parent}) =>
    HmmNote(
      id: id,
      uuid: 'u$id',
      subject: subject,
      authorId: 1,
      catalogId: catalog,
      parentNoteId: parent,
      createDate: DateTime(2026, 1, id),
    );

final _notes = [
  _n(examId, 'Annual exam 2026', catalog: _case, parent: anchorId),
  _n(kneeId, 'Knee physio', catalog: _case, parent: anchorId),
  _n(10, 'Blood test form', parent: examId),
  _n(11, 'Results', parent: examId),
  _n(12, 'Physio exercises', parent: kneeId),
  _n(13, 'Changed family doctor', parent: anchorId),
  _n(14, 'Grocery list'),
];

NotesListData _corpus() => NotesListData(
  all: _notes,
  catalogsById: const {},
  catalogDomainById: const {_general: 'General', _case: 'HealthMan'},
  anchorDomainById: const {anchorId: 'HealthMan'},
  targetsById: const {
    examId: (domain: 'HealthMan', subject: 'Annual exam 2026'),
    kneeId: (domain: 'HealthMan', subject: 'Knee physio'),
  },
);

List<int> _run(NoteQuery q) {
  final r = InMemoryNoteQueryEngine(
    cache: NoteTextIndexCache(),
    keyOf: (n) =>
        (noteId: n.id, version: 'v', locale: 'en', parentTitle: '', tags: ''),
    titleOf: (n) => n.subject,
    pinyin: _NoPinyin(),
  ).evaluate(q, _corpus(), now: DateTime(2026, 3, 15), firstDayOfWeek: 1);
  return [
    for (final g in r.groups)
      for (final h in g.hits) h.note.id,
  ];
}

void main() {
  test("Attached to a case returns exactly that case's notes", () {
    expect(_run(const NoteQuery(tokens: [ParentToken('u$examId')])).toSet(), {
      10,
      11,
    });
  });

  test('parent suggestions include a case by its title', () {
    final l = lookupAppLocalizations(const Locale('en'));
    final tokens = [
      for (final s in suggestTokens(
        'annual',
        _corpus(),
        const [],
        l,
        titleOf: (n) => n.subject,
      ))
        s.token,
    ];
    expect(tokens, contains(const ParentToken('u$examId')));
  });

  test('cases and their notes count under Health', () {
    final c = _corpus();
    expect(c.countsByDomain['HealthMan'], 6);
    expect(c.countsByDomain['General'], 1);
  });
}
