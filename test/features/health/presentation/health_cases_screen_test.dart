import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/presentation/screens/health_cases_screen.dart';
import 'package:hmm_console/features/health/presentation/widgets/health_cases_section.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Cases implements IHealthCaseRepository {
  _Cases(this.cases);
  final List<HealthCase> cases;
  @override
  Future<List<HealthCase>> listCases() async => cases;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

final _anchor = HmmNote(
  id: 50,
  uuid: 'hmm-subsystem-health',
  subject: 'Health',
  authorId: 1,
  catalogId: 9,
  createDate: DateTime(2026, 1, 1),
);

HealthCase _k(int id, String t, DateTime? d) =>
    HealthCase(id: id, title: t, date: d);

final _five = [
  _k(5, 'Annual exam 2026', DateTime(2026, 3, 14)),
  _k(4, 'Flu shot', DateTime(2025, 10, 21)),
  _k(3, 'Knee physio', DateTime(2025, 9, 2)),
  _k(2, 'Annual exam 2024', DateTime(2024, 3, 6)),
  _k(1, 'Old note dump', null),
];

Future<List<String>> _mount(
  WidgetTester t,
  List<HealthCase> cases,
  Widget home,
) async {
  t.view.physicalSize = const Size(500, 1600);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/h',
    routes: [
      GoRoute(path: '/h', builder: (_, _) => home),
      for (final p in [
        '/health/cases',
        '/health/cases/new',
        '/health/cases/:id',
      ])
        GoRoute(
          path: p,
          builder: (_, s) {
            visited.add(s.uri.toString());
            return const Scaffold(body: Text('stub'));
          },
        ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        healthCaseRepositoryModeProvider.overrideWith((ref) => _Cases(cases)),
        healthAnchorProvider.overrideWith((ref) async => _anchor),
        attachedNotesProvider.overrideWith((ref, id) async => const []),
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

const _section = Scaffold(
  body: SingleChildScrollView(child: HealthCasesSection()),
);

void main() {
  testWidgets('hub: the 3 newest cases, then All cases (5)', (t) async {
    final visited = await _mount(t, _five, _section);
    expect(find.byKey(const Key('health-hub-case-5')), findsOneWidget);
    expect(find.byKey(const Key('health-hub-case-4')), findsOneWidget);
    expect(find.byKey(const Key('health-hub-case-3')), findsOneWidget);
    expect(find.byKey(const Key('health-hub-case-2')), findsNothing);
    expect(find.text('All cases (5) ›'), findsOneWidget);
    await t.tap(find.byKey(const Key('health-hub-all-cases')));
    await t.pumpAndSettle();
    expect(visited, ['/health/cases']);
  });

  testWidgets('hub: 3 cases, no All cases link; New case is a header button', (
    t,
  ) async {
    await _mount(t, _five.take(3).toList(), _section);
    expect(find.byKey(const Key('health-hub-all-cases')), findsNothing);
    final newCase = find.byKey(const Key('health-hub-new-case'));
    expect(newCase, findsOneWidget);
    expect(t.widget(newCase), isA<TextButton>());
  });

  testWidgets('All cases: grouped by year, undated last', (t) async {
    await _mount(t, _five, const HealthCasesScreen());
    double y(String text) => t.getTopLeft(find.text(text).last).dy;
    expect(y('2026'), lessThan(y('2025')));
    expect(y('2025'), lessThan(y('2024')));
    expect(y('2024'), lessThan(y('No date')));
    expect(y('Flu shot'), lessThan(y('Knee physio')));
  });

  testWidgets('All cases: the 2025 chip narrows the list', (t) async {
    await _mount(t, _five, const HealthCasesScreen());
    await t.tap(find.byKey(const Key('health-cases-year-2025')));
    await t.pumpAndSettle();
    expect(find.text('Flu shot'), findsOneWidget);
    expect(find.text('Knee physio'), findsOneWidget);
    expect(find.text('Annual exam 2026'), findsNothing);
    expect(find.text('Old note dump'), findsNothing);
  });

  testWidgets('All cases: search, new, and opening a case', (t) async {
    final visited = await _mount(t, _five, const HealthCasesScreen());
    await t.enterText(find.byKey(const Key('health-cases-search')), 'exam');
    await t.pumpAndSettle();
    expect(find.text('Annual exam 2026'), findsOneWidget);
    expect(find.text('Annual exam 2024'), findsOneWidget);
    expect(find.text('Flu shot'), findsNothing);
    await t.tap(find.text('Annual exam 2026'));
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('stub'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-cases-new')));
    await t.pumpAndSettle();
    expect(visited, ['/health/cases/5', '/health/cases/new']);
  });
}
