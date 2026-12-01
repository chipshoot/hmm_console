import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/settings/settings_controller.dart';
import 'package:hmm_console/features/activity/domain/activity.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/activity/states/last_activity.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/features/glucose/states/last_glucose_reading.dart';
import 'package:hmm_console/features/health/presentation/logs/health_log_registry.dart';
import 'package:hmm_console/features/health/presentation/widgets/health_log_tiles.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LastGlucose extends LastGlucoseReadingNotifier {
  _LastGlucose(this.r);
  final GlucoseReading? r;
  @override
  Future<GlucoseReading?> build() async => r;
}

final _reading = GlucoseReading(
  id: 'g1',
  takenAt: OffsetDateTime.fromLocal(DateTime(2026, 11, 30, 8, 5)),
  glucose: const GlucoseValue(6.2, GlucoseUnit.mmoll),
);

Future<(List<String>, ProviderContainer)> _mount(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
  Activity? lastActivity,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  t.view.physicalSize = const Size(500, 1400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final visited = <String>[];
  GoRoute stub(String p) => GoRoute(
    path: p,
    builder: (_, s) {
      visited.add(s.uri.toString());
      return const Scaffold(body: Text('stub'));
    },
  );
  final router = GoRouter(
    initialLocation: '/h',
    routes: [
      GoRoute(
        path: '/h',
        builder: (_, _) =>
            Scaffold(body: ListView(children: const [HealthLogsSection()])),
      ),
      stub('/glucose'),
      stub('/glucose/new'),
      stub('/activity'),
      stub('/activity/new'),
    ],
  );
  final container = ProviderContainer(
    overrides: [
      lastGlucoseReadingProvider.overrideWith(() => _LastGlucose(_reading)),
      lastActivityProvider.overrideWith((ref) async => lastActivity),
      glucoseDisplayUnitProvider.overrideWithBuild(
        (ref, _) => GlucoseUnit.mmoll,
      ),
    ],
  );
  addTearDown(container.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return (visited, container);
}

void main() {
  test('shownHealthLogs: null is all, unknown ids drop out', () {
    expect(shownHealthLogs(null), ['glucose', 'activity']);
    expect(shownHealthLogs(['activity', 'bp']), ['activity']);
    expect(shownHealthLogs(const []), isEmpty);
    expect(shownHealthLogs(['activity', 'glucose']), ['activity', 'glucose']);
  });

  testWidgets('tiles show the latest reading; tap opens, + adds', (t) async {
    final (visited, _) = await _mount(t);
    final glucose = find.byKey(const Key('health-log-glucose'));
    expect(
      find.descendant(of: glucose, matching: find.textContaining('6.2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: glucose, matching: find.textContaining('mmol/L')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('health-log-activity')),
        matching: find.text('No entries'),
      ),
      findsOneWidget,
    );
    await t.tap(glucose);
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('stub'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-log-add-glucose')));
    await t.pumpAndSettle();
    expect(visited, ['/glucose', '/glucose/new']);
  });

  testWidgets('an activity tile shows its kind and duration', (t) async {
    await _mount(
      t,
      lastActivity: Activity(
        id: 'a1',
        kind: 'health.walk',
        start: OffsetDateTime.fromLocal(DateTime(2026, 11, 30, 7, 10)),
        durationMinutes: 32,
      ),
    );
    final tile = find.byKey(const Key('health-log-activity'));
    expect(
      find.descendant(of: tile, matching: find.textContaining('32')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.textContaining('Walk')),
      findsOneWidget,
    );
  });

  testWidgets('Edit logs: switching Activity off hides its tile', (t) async {
    final (_, c) = await _mount(t);
    expect(find.byKey(const Key('health-logs-add-tile')), findsNothing);
    await t.tap(find.byKey(const Key('health-logs-edit')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-logs-switch-activity')));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).value!.healthHubLogs, ['glucose']);
    Navigator.of(
      t.element(find.byKey(const Key('health-logs-switch-activity'))),
    ).pop();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('health-log-activity')), findsNothing);
    expect(find.byKey(const Key('health-logs-add-tile')), findsOneWidget);
  });

  testWidgets('no logs shown: only the Add a log tile', (t) async {
    SharedPreferences.setMockInitialValues({});
    final (_, c) = await _mount(t);
    await c.read(settingsProvider.notifier).setHealthHubLogs(const []);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('health-log-glucose')), findsNothing);
    expect(find.byKey(const Key('health-log-activity')), findsNothing);
    expect(find.byKey(const Key('health-logs-add-tile')), findsOneWidget);
  });

  testWidgets('reordering in Edit logs saves the new order', (t) async {
    final (_, c) = await _mount(t);
    await t.tap(find.byKey(const Key('health-logs-edit')));
    await t.pumpAndSettle();
    final handle = find.byKey(const Key('health-logs-handle-activity'));
    await t.drag(handle, const Offset(0, -200));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).value!.healthHubLogs, [
      'activity',
      'glucose',
    ]);
  });

  testWidgets('every log tile is the same height', (t) async {
    await _mount(t);
    final glucose = t.getSize(find.byKey(const Key('health-log-glucose')));
    final activity = t.getSize(find.byKey(const Key('health-log-activity')));
    expect(glucose.height, activity.height);
  });

  testWidgets('the Add a log tile matches the log tiles', (t) async {
    final (_, c) = await _mount(t);
    await c.read(settingsProvider.notifier).setHealthHubLogs(const ['glucose']);
    await t.pumpAndSettle();
    final glucose = t.getSize(find.byKey(const Key('health-log-glucose')));
    final add = t.getSize(find.byKey(const Key('health-logs-add-tile')));
    expect(add.height, glucose.height);
  });

  testWidgets('the reading uses the medium title size', (t) async {
    await _mount(t);
    final rich = t.widget<RichText>(
      find.descendant(
        of: find.byKey(const Key('health-log-glucose')),
        matching: find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().startsWith('6.2'),
        ),
      ),
    );
    final context = t.element(find.byKey(const Key('health-log-glucose')));
    expect(
      // Text.rich wraps our span in the default style; ours is the child.
      ((rich.text as TextSpan).children!.first as TextSpan).style?.fontSize,
      Theme.of(context).textTheme.titleMedium?.fontSize,
    );
  });
}
