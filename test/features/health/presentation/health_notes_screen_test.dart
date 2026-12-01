import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/features/health/presentation/screens/health_notes_screen.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('lists the anchor notes; New health note attaches to Health', (
    t,
  ) async {
    final anchor = HmmNote(
      id: 50,
      uuid: 'hmm-subsystem-health',
      subject: 'Health',
      authorId: 1,
      catalogId: 9,
      createDate: DateTime(2026, 1, 1),
    );
    final note = HmmNote(
      id: 21,
      uuid: 'n21',
      subject: 'Changed family doctor',
      authorId: 1,
      catalogId: 1,
      parentNoteId: 50,
      createDate: DateTime(2026, 1, 1),
    );
    final visited = <String>[];
    final router = GoRouter(
      initialLocation: '/health/notes',
      routes: [
        GoRoute(
          path: '/health/notes',
          builder: (_, _) => const HealthNotesScreen(),
        ),
        GoRoute(
          path: '/notes/new',
          builder: (_, s) {
            visited.add(s.uri.toString());
            return const Scaffold(body: Text('editor'));
          },
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          healthAnchorProvider.overrideWith((ref) async => anchor),
          attachedNotesProvider.overrideWith(
            (ref, id) async => id == 50 ? [note] : const [],
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Health notes'), findsWidgets);
    expect(find.text('Changed family doctor'), findsOneWidget);
    await t.tap(find.byKey(const Key('health-notes-new')));
    await t.pumpAndSettle();
    expect(visited, ['/notes/new?parent=50']);
  });
}
