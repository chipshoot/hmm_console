import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/resolver/attachment_resolver.dart';
import 'package:hmm_console/core/data/attachments/widgets/attachment_image.dart';
import 'package:hmm_console/features/health/presentation/widgets/health_case_documents.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _NullResolver implements IAttachmentResolver {
  @override
  Future<Uint8List?> resolve(AttachmentRef ref) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

VaultRef _img(String path, {bool sensitive = false}) => VaultRef(
  path: path,
  originalName: path.split('/').last,
  contentType: 'image/jpeg',
  byteSize: 10,
  sensitive: sensitive,
);

VaultRef _pdf(String path) => VaultRef(
  path: path,
  originalName: path.split('/').last,
  contentType: 'application/pdf',
  byteSize: 10,
);

HmmNote _note(
  int id,
  String subject,
  DateTime date, {
  NoteAttachments? attachments,
}) => HmmNote(
  id: id,
  uuid: 'n$id',
  subject: subject,
  authorId: 1,
  catalogId: 1,
  parentNoteId: 7,
  createDate: date,
  attachments: attachments,
);

Future<List<String>> _mount(WidgetTester t, List<HmmNote> notes) async {
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/c',
    routes: [
      GoRoute(
        path: '/c',
        builder: (_, _) => Scaffold(
          body: ListView(children: const [HealthCaseDocuments(caseId: 7)]),
        ),
      ),
      GoRoute(
        path: '/notes/:id',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('note'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        attachedNotesProvider.overrideWith((ref, id) async => notes),
        attachmentResolverProvider.overrideWith((ref) async => _NullResolver()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return visited;
}

void main() {
  group('caseDocuments', () {
    test('newest note first; primary image, images, then files', () {
      final older = _note(
        1,
        'Referral',
        DateTime(2026, 10, 1),
        attachments: NoteAttachments(files: [_pdf('v/referral.pdf')]),
      );
      final newer = _note(
        2,
        'Lab results',
        DateTime(2026, 11, 20),
        attachments: NoteAttachments(
          primaryImage: _img('v/cover.jpg'),
          images: [_img('v/page2.jpg')],
          files: [_pdf('v/labs.pdf')],
        ),
      );
      final none = _note(3, 'Plain', DateTime(2026, 12, 1));
      final docs = caseDocuments([older, none, newer]);
      expect(docs.map((d) => d.name), [
        'cover.jpg',
        'page2.jpg',
        'labs.pdf',
        'referral.pdf',
      ]);
      expect(docs.first.note.id, 2);
      expect(docs.map((d) => d.isImage), [true, true, false, false]);
    });

    test('sensitive marks the document', () {
      final n = _note(
        1,
        'ID',
        DateTime(2026, 11, 1),
        attachments: NoteAttachments(
          images: [_img('v/id.jpg', sensitive: true)],
        ),
      );
      expect(caseDocuments([n]).single.sensitive, isTrue);
    });

    test('a file with no name still shows something', () {
      final n = _note(
        1,
        'Scan',
        DateTime(2026, 11, 1),
        attachments: NoteAttachments(
          files: [
            const VaultRef(
              path: 'v/x',
              contentType: 'application/pdf',
              byteSize: 1,
            ),
          ],
        ),
      );
      expect(caseDocuments([n]).single.name, isNotEmpty);
    });
  });

  testWidgets('empty shows the hint', (t) async {
    await _mount(t, [_note(1, 'Plain', DateTime(2026, 11, 1))]);
    expect(find.byKey(const Key('health-case-documents-empty')), findsOne);
  });

  testWidgets('a sensitive image shows a lock, not a thumbnail', (t) async {
    await _mount(t, [
      _note(
        1,
        'ID',
        DateTime(2026, 11, 1),
        attachments: NoteAttachments(
          images: [_img('v/id.jpg', sensitive: true), _img('v/ok.jpg')],
        ),
      ),
    ]);
    expect(find.byKey(const Key('health-case-doc-lock')), findsOneWidget);
    // Only the non-sensitive image is drawn.
    expect(find.byType(AttachmentImage), findsOneWidget);
    final thumb = t.widget<AttachmentImage>(find.byType(AttachmentImage));
    expect((thumb.ref! as VaultRef).path, 'v/ok.jpg');
  });

  testWidgets('tap opens the note', (t) async {
    final visited = await _mount(t, [
      _note(
        5,
        'Lab results',
        DateTime(2026, 11, 1),
        attachments: NoteAttachments(files: [_pdf('v/labs.pdf')]),
      ),
    ]);
    // A file tile names the file; the note's title lives under Notes only.
    expect(find.text('labs.pdf'), findsOneWidget);
    expect(find.text('Lab results'), findsNothing);
    await t.tap(find.byKey(const Key('health-case-doc-0')));
    await t.pumpAndSettle();
    expect(visited, ['/notes/5']);
  });

  testWidgets('photos are tiles: no picker file name, no repeated note title, '
      'not list rows', (t) async {
    await _mount(t, [
      _note(
        1,
        '早上查体',
        DateTime(2026, 11, 28),
        attachments: NoteAttachments(
          images: [_img('v/image_picker_A.jpg'), _img('v/image_picker_B.jpg')],
        ),
      ),
    ]);
    expect(find.byKey(const Key('health-case-doc-0')), findsOneWidget);
    expect(find.byKey(const Key('health-case-doc-1')), findsOneWidget);
    expect(find.text('image_picker_A.jpg'), findsNothing);
    expect(find.text('早上查体'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('health-case-documents')),
        matching: find.byType(ListTile),
      ),
      findsNothing,
    );
    // Both tiles sit side by side on one line.
    expect(
      t.getTopLeft(find.byKey(const Key('health-case-doc-0'))).dy,
      t.getTopLeft(find.byKey(const Key('health-case-doc-1'))).dy,
    );
  });
}
