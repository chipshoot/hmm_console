import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/theme/app_colors.dart';
import 'package:hmm_console/core/theme/theme.dart';
import 'package:hmm_console/features/dashboard/domain/home_tiles.dart';
import 'package:hmm_console/features/activity/states/last_activity.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/features/glucose/states/last_glucose_reading.dart';
import 'package:hmm_console/features/health/data/i_health_card_repository.dart';
import 'package:hmm_console/features/health/states/health_appointments_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contacts/data/contact_repository_fakes.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';
import 'package:hmm_console/features/health/presentation/screens/health_hub_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Repo implements IHealthCardRepository {
  _Repo(this.card);
  final HealthCard? card;
  @override
  Future<HealthCard?> getCard() async => card;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Cases implements IHealthCaseRepository {
  _Cases(this.cases);
  final List<HealthCase> cases;
  @override
  Future<List<HealthCase>> listCases() async => cases;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _NoGlucose extends LastGlucoseReadingNotifier {
  @override
  Future<GlucoseReading?> build() async => null;
}

final _today = DateUtils.dateOnly(DateTime.now());

HmmNote _note(int id, {int? parent}) => HmmNote(
  id: id,
  uuid: 'n$id',
  subject: 'note $id',
  authorId: 1,
  catalogId: 1,
  parentNoteId: parent,
  createDate: DateTime(2026, 1, 1),
);

final _anchor = HmmNote(
  id: 50,
  uuid: 'hmm-subsystem-health',
  subject: 'Health',
  authorId: 1,
  catalogId: 9,
  createDate: DateTime(2026, 1, 1),
);

Future<List<String>> _mount(
  WidgetTester t, {
  IHealthCardRepository Function()? repo,
  IHealthCaseRepository Function()? cases,
  double width = 400,
  Map<int, List<HmmNote>> notesByParent = const {},
  ThemeData? theme,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(width, 2000);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/health',
    routes: [
      GoRoute(path: '/health', builder: (_, _) => const HealthHubScreen()),
      GoRoute(
        path: '/glucose',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('glucose'));
        },
      ),
      GoRoute(
        path: '/activity',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('activity'));
        },
      ),
      GoRoute(
        path: '/health/card',
        builder: (_, _) => const Scaffold(body: Text('card')),
      ),
      for (final path in ['/health/notes', '/health/cases/:id'])
        GoRoute(
          path: path,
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
        healthCardRepositoryModeProvider.overrideWith(
          (ref) => (repo ?? () => _Repo(null))(),
        ),
        healthCaseRepositoryModeProvider.overrideWith(
          (ref) => (cases ?? () => _Cases(const []))(),
        ),
        healthAnchorProvider.overrideWith((ref) async => _anchor),
        contactRepositoryModeProvider.overrideWithValue(
          InMemoryContactRepository(),
        ),
        lastGlucoseReadingProvider.overrideWith(_NoGlucose.new),
        healthAppointmentsProvider.overrideWith((ref) async => const []),
        lastActivityProvider.overrideWith((ref) async => null),
        glucoseDisplayUnitProvider.overrideWithBuild(
          (ref, _) => GlucoseUnit.mmoll,
        ),
        attachedNotesProvider.overrideWith(
          (ref, id) async => notesByParent[id] ?? const [],
        ),
      ],
      child: MaterialApp.router(
        theme: theme,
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
  testWidgets('no card yet: the row offers to add one', (t) async {
    await _mount(t);
    expect(
      find.descendant(
        of: find.byKey(const Key('health-hub-card')),
        matching: find.text('Add health card'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a card shows province, masked number and expiry', (t) async {
    await _mount(
      t,
      repo: () => _Repo(
        HealthCard(
          province: 'Ontario',
          number: '1234567890',
          expiryDate: DateTime(_today.year + 2, 5, 12),
        ),
      ),
    );
    expect(find.textContaining('Ontario'), findsOneWidget);
    expect(find.textContaining('•••••••890'), findsOneWidget);
    expect(find.textContaining('Expires '), findsOneWidget);
  });

  testWidgets('a past expiry reads Expired', (t) async {
    await _mount(
      t,
      repo: () => _Repo(
        HealthCard(
          number: '1234567890',
          expiryDate: _today.subtract(const Duration(days: 3)),
        ),
      ),
    );
    expect(find.text('Expired'), findsOneWidget);
  });

  testWidgets('Cloud API mode: the card row says unavailable', (t) async {
    await _mount(t, repo: () => throw const HealthCardCloudApiUnavailable());
    expect(find.text('Not available in Cloud API mode'), findsOneWidget);
  });

  testWidgets('the Logs section shows a tile for glucose and activity', (
    t,
  ) async {
    await _mount(t);
    expect(find.byKey(const Key('health-log-glucose')), findsOneWidget);
    expect(find.byKey(const Key('health-log-activity')), findsOneWidget);
    expect(find.byKey(const Key('health-logs-edit')), findsOneWidget);
  });

  testWidgets('cases are listed newest first with their note counts', (
    t,
  ) async {
    final visited = await _mount(
      t,
      cases: () => _Cases([
        HealthCase(
          id: 2,
          title: 'Annual exam 2026',
          date: DateTime(2026, 3, 14),
        ),
        HealthCase(id: 1, title: 'Knee physio', date: DateTime(2025, 11, 2)),
      ]),
      notesByParent: {
        2: [_note(10, parent: 2), _note(11, parent: 2)],
      },
    );
    final exam = find.byKey(const Key('health-hub-case-2'));
    final knee = find.byKey(const Key('health-hub-case-1'));
    expect(exam, findsOneWidget);
    expect(knee, findsOneWidget);
    expect(t.getTopLeft(exam).dy, lessThan(t.getTopLeft(knee).dy));
    expect(find.descendant(of: exam, matching: find.text('2')), findsOneWidget);
    await t.ensureVisible(exam);
    await t.tap(exam);
    await t.pumpAndSettle();
    expect(visited, ['/health/cases/2']);
  });

  testWidgets('Health notes shows its count and opens the notes screen', (
    t,
  ) async {
    final visited = await _mount(
      t,
      notesByParent: {
        50: [
          _note(20, parent: 50),
          _note(21, parent: 50),
          _note(22, parent: 50),
        ],
      },
    );
    final row = find.byKey(const Key('health-hub-notes'));
    expect(find.descendant(of: row, matching: find.text('3')), findsOneWidget);
    await t.ensureVisible(row);
    await t.tap(row);
    await t.pumpAndSettle();
    expect(visited, ['/health/notes']);
  });

  testWidgets('New case opens the case form', (t) async {
    final visited = await _mount(t);
    final button = find.byKey(const Key('health-hub-new-case'));
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(visited, ['/health/cases/new']);
  });

  testWidgets('Cloud API mode: cases say unavailable, other rows still show', (
    t,
  ) async {
    await _mount(t, cases: () => throw const HealthCasesCloudApiUnavailable());
    expect(
      find.byKey(const Key('health-hub-cases-unavailable')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('health-hub-new-case')), findsNothing);
    expect(find.byKey(const Key('health-hub-card')), findsOneWidget);
    expect(find.byKey(const Key('health-log-glucose')), findsOneWidget);
    expect(find.byKey(const Key('health-log-activity')), findsOneWidget);
  });

  testWidgets('phone: card, Logs, Providers, then Notes & cases', (t) async {
    await _mount(t);
    double y(String key) => t.getTopLeft(find.byKey(Key(key))).dy;
    expect(y('health-hub-card'), lessThan(y('health-logs-edit')));
    expect(y('health-logs-edit'), lessThan(y('health-providers-all')));
    expect(y('health-providers-all'), lessThan(y('health-hub-notes')));
  });

  testWidgets('phone keeps the single list with its dividers', (t) async {
    await _mount(t, width: 390);
    expect(find.byKey(const Key('health-hub-wide')), findsNothing);
    expect(find.byType(Divider), findsNWidgets(3));
  });

  testWidgets('iPhone landscape keeps the phone hub', (t) async {
    await _mount(t, width: 852);
    t.view.physicalSize = const Size(852, 393);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('health-hub-wide')), findsNothing);
  });

  testWidgets('719 wide is still the phone layout', (t) async {
    await _mount(t, width: 719);
    expect(find.byKey(const Key('health-hub-wide')), findsNothing);
  });

  for (final width in [834.0, 1194.0]) {
    testWidgets('wide ($width): two card columns', (t) async {
      await _mount(t, width: width);
      expect(find.byKey(const Key('health-hub-wide')), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
      double x(String key) => t.getTopLeft(find.byKey(Key(key))).dx;
      double y(String key) => t.getTopLeft(find.byKey(Key(key))).dy;
      for (final k in [
        'health-hub-card',
        'health-logs-edit',
        'health-providers-all',
        'health-appointments-new',
        'health-hub-notes',
      ]) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
      // Left: card, Logs, Providers. Right: Appointments, Notes & cases.
      expect(y('health-hub-card'), lessThan(y('health-logs-edit')));
      expect(y('health-logs-edit'), lessThan(y('health-providers-all')));
      expect(
        x('health-hub-card'),
        lessThan(x('health-appointments-new') - width / 4),
      );
      expect(y('health-appointments-new'), lessThan(y('health-hub-notes')));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('wide: cards are white on the grey page, like iOS', (t) async {
    await _mount(t, width: 1194, theme: AppTheme.lightThemeData);
    final card = t.widget<Card>(
      find
          .ancestor(
            of: find.byKey(const Key('health-hub-card')),
            matching: find.byType(Card),
          )
          .first,
    );
    expect(card.color, AppColors.light.secondaryGroupedBackground);
    expect(AppTheme.lightThemeData.scaffoldBackgroundColor, isNot(card.color));
  });

  testWidgets('wide: log tiles sit three to a row', (t) async {
    await _mount(t, width: 1194);
    final glucose = t.getRect(find.byKey(const Key('health-log-glucose')));
    final activity = t.getRect(find.byKey(const Key('health-log-activity')));
    final logs = t.getRect(
      find
          .ancestor(
            of: find.byKey(const Key('health-log-glucose')),
            matching: find.byType(Wrap),
          )
          .first,
    );
    expect(activity.top, glucose.top);
    expect(glucose.width, lessThan(logs.width / 3 + 1));
    expect(glucose.width, greaterThan(logs.width / 3 - 12));
  });

  testWidgets('phone log tiles stay two to a row', (t) async {
    await _mount(t, width: 390);
    final glucose = t.getRect(find.byKey(const Key('health-log-glucose')));
    final logs = t.getRect(
      find
          .ancestor(
            of: find.byKey(const Key('health-log-glucose')),
            matching: find.byType(Wrap),
          )
          .first,
    );
    expect(glucose.width, greaterThan(logs.width / 2 - 8));
  });

  testWidgets('wide content is at most 1100 wide and centred', (t) async {
    await _mount(t, width: 1600);
    final box = find.byKey(const Key('health-hub-wide'));
    expect(t.getSize(box).width, lessThanOrEqualTo(1100));
    expect(t.getCenter(box).dx, closeTo(800, 1));
  });

  test('the dashboard has a Health tile and keeps Glucose and Activity', () {
    final routes = homeTiles.map((t) => t.route).toList();
    expect(routes, containsAll(['health', 'glucose', 'activity']));
  });
}
