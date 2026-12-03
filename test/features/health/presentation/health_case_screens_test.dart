import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/presentation/screens/health_case_form_screen.dart';
import 'package:hmm_console/features/health/presentation/screens/health_case_screen.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Cases implements IHealthCaseRepository {
  _Cases([List<HealthCase>? seed]) : cases = [...?seed];
  final List<HealthCase> cases;
  final created = <(HealthCase, int)>[];
  final updated = <HealthCase>[];
  final deleted = <(int, int)>[];

  /// When true every write throws, like a full disk or a sync conflict.
  bool fail = false;

  @override
  Future<List<HealthCase>> listCases() async => cases;
  @override
  Future<HealthCase?> getCase(int id) async =>
      cases.where((c) => c.id == id).firstOrNull;
  @override
  Future<HealthCase> createCase(HealthCase c, {required int anchorId}) async {
    if (fail) throw StateError('write failed');
    created.add((c, anchorId));
    return c;
  }

  @override
  Future<HealthCase> updateCase(HealthCase c) async {
    if (fail) throw StateError('write failed');
    updated.add(c);
    return c;
  }

  @override
  Future<void> deleteCase(int id, {required int moveNotesTo}) async {
    if (fail) throw StateError('write failed');
    deleted.add((id, moveNotesTo));
    cases.removeWhere((c) => c.id == id);
  }
}

final _anchor = HmmNote(
  id: 50,
  uuid: 'hmm-subsystem-health',
  subject: 'Health',
  authorId: 1,
  catalogId: 9,
  createDate: DateTime(2026, 1, 1),
);

HmmNote _note(int id, String subject, int parent) => HmmNote(
  id: id,
  uuid: 'n$id',
  subject: subject,
  authorId: 1,
  catalogId: 1,
  parentNoteId: parent,
  createDate: DateTime(2026, 1, 1),
);

final _exam = HealthCase(
  id: 7,
  title: 'Annual exam 2026',
  date: DateTime(2026, 3, 14),
  extraFields: const {'doctor': 'Dr Li'},
);

Future<List<String>> _mount(
  WidgetTester t,
  _Cases repo,
  String start, {
  Map<int, List<HmmNote>> notesByParent = const {},
}) async {
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/health',
    routes: [
      GoRoute(
        path: '/health',
        builder: (_, _) => const Scaffold(body: Text('hub')),
      ),
      GoRoute(
        path: '/health/cases/new',
        builder: (_, _) => const HealthCaseFormScreen(),
      ),
      GoRoute(
        path: '/health/cases/:id',
        builder: (_, s) =>
            HealthCaseScreen(caseId: int.parse(s.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, s) => HealthCaseFormScreen(
              caseId: int.parse(s.pathParameters['id']!),
            ),
          ),
        ],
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
        healthCaseRepositoryModeProvider.overrideWith((ref) => repo),
        healthAnchorProvider.overrideWith((ref) async => _anchor),
        attachedNotesProvider.overrideWith(
          (ref, id) async => notesByParent[id] ?? const [],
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
  router.push(start);
  await t.pumpAndSettle();
  return visited;
}

void main() {
  testWidgets('form: an empty title is refused and nothing is saved', (
    t,
  ) async {
    final repo = _Cases();
    await _mount(t, repo, '/health/cases/new');
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('form: a new case defaults to today, saves and goes back', (
    t,
  ) async {
    final repo = _Cases();
    await _mount(t, repo, '/health/cases/new');
    final today = DateUtils.dateOnly(DateTime.now());
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      '  Annual exam 2026  ',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
    final (c, anchorId) = repo.created.single;
    expect(c.title, 'Annual exam 2026');
    expect(c.date, today);
    expect(anchorId, 50);
    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('form edit: prefilled, and saving keeps unknown fields', (
    t,
  ) async {
    final repo = _Cases([_exam]);
    await _mount(t, repo, '/health/cases/7/edit');
    expect(find.text('Annual exam 2026'), findsOneWidget);
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      'Annual exam',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    final saved = repo.updated.single;
    expect(saved.id, 7);
    expect(saved.title, 'Annual exam');
    expect(saved.date, DateTime(2026, 3, 14));
    expect(saved.extraFields, {'doctor': 'Dr Li'});
  });

  testWidgets('case screen shows the case and its notes; New note attaches', (
    t,
  ) async {
    final visited = await _mount(
      t,
      _Cases([_exam]),
      '/health/cases/7',
      notesByParent: {
        7: [_note(10, 'Blood test form', 7)],
      },
    );
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
    expect(find.text('Annual exam 2026'), findsWidgets);
    expect(find.byKey(const Key('health-case-date')), findsOneWidget);
    expect(find.text('Blood test form'), findsOneWidget);
    await t.tap(find.byKey(const Key('health-case-new-note')));
    await t.pumpAndSettle();
    expect(visited, ['/notes/new?parent=7']);
  });

  testWidgets('delete: cancel keeps the case', (t) async {
    final repo = _Cases([_exam]);
    await _mount(t, repo, '/health/cases/7');
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(repo.deleted, isEmpty);
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
  });

  testWidgets('delete: says the notes stay, moves them to Health, goes back', (
    t,
  ) async {
    final repo = _Cases([_exam]);
    await _mount(
      t,
      repo,
      '/health/cases/7',
      notesByParent: {
        7: [_note(10, 'a', 7), _note(11, 'b', 7)],
      },
    );
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Its 2 notes stay, under Health.'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('health-case-delete-confirm')));
    await t.pumpAndSettle();
    expect(repo.deleted, [(7, 50)]);
    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('a failed save says so and stays on the form', (t) async {
    final repo = _Cases()..fail = true;
    await _mount(t, repo, '/health/cases/new');
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      'Annual exam 2026',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't save the case"), findsOneWidget);
    expect(find.byKey(const Key('health-case-form-title')), findsOneWidget);
    // Still editable: the Save button is not stuck in its busy state.
    repo.fail = false;
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
  });

  testWidgets('a failed delete says so and stays on the case', (t) async {
    final repo = _Cases([_exam])..fail = true;
    await _mount(t, repo, '/health/cases/7');
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-case-delete-confirm')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't delete the case"), findsOneWidget);
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
  });

  testWidgets('a missing case says it no longer exists', (t) async {
    await _mount(t, _Cases(), '/health/cases/99');
    expect(find.text('This case no longer exists'), findsOneWidget);
    expect(find.byKey(const Key('health-case-delete')), findsNothing);
  });
}
