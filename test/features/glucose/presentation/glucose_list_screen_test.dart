import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/help/help_registry.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/features/glucose/presentation/screens/glucose_report_screen.dart';
import 'package:hmm_console/features/glucose/states/glucose_trends_state.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/help/help_button.dart';
import 'package:hmm_console/core/navigation/route_names.dart';
import 'package:hmm_console/core/widgets/hmm_icon_button.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/contract/glucose_errors.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/import/glucose_import_runner.dart';
import 'package:hmm_console/features/glucose/import/glucose_importer.dart';
import 'package:hmm_console/features/glucose/presentation/screens/glucose_list_screen.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_cloud_api_message.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_row.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_table_row.dart';
import 'package:hmm_console/features/glucose/states/glucose_list_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../support/fake_glucose_repository.dart';

class _Range extends GlucoseRangeNotifier {
  _Range(this._r);
  final GlucoseRange? _r;
  @override
  GlucoseRange? build() => _r;
}

class _Unit extends GlucoseDisplayUnitNotifier {
  @override
  GlucoseUnit build() => GlucoseUnit.mmoll;
}

class _ImportOn extends GlucoseImportOnDeviceNotifier {
  _ImportOn(this._on);
  final bool _on;
  @override
  bool build() => _on;
}

class _FakeRunner extends GlucoseImportRunner {
  _FakeRunner(this.result)
    : super(
        importer: () => throw UnimplementedError(),
        prefs: GlucoseImportPrefs(),
        isIOS: () => true,
        isCloudApi: () => false,
        importOnDevice: () async => true,
        waitingForFirstSync: () => false,
      );

  final GlucoseImportResult? result;
  int calls = 0;

  @override
  Future<GlucoseImportResult?> importNow() async {
    calls++;
    return result;
  }
}

final _now = DateTime(2026, 11, 22, 10);

GlucoseReading _r(
  String id,
  OffsetDateTime at, {
  num value = 6.2,
  GlucoseUnit unit = GlucoseUnit.mmoll,
  GlucoseContext? context,
  GlucoseSource source = GlucoseSource.manual,
}) => GlucoseReading(
  id: id,
  takenAt: at,
  glucose: GlucoseValue(value, unit),
  context: context,
  source: source,
);

OffsetDateTime _local(int d, int h, [int m = 0]) =>
    OffsetDateTime.fromLocal(DateTime(2026, 11, d, h, m));

const _range = GlucoseRange(low: 4, high: 7, unit: GlucoseUnit.mmoll);

class _FailingTrends extends GlucoseTrendsNotifier {
  _FailingTrends(super.period);
  @override
  Future<GlucoseTrendsData> build() async => throw StateError('read failed');
}

Future<void> _mount(
  WidgetTester tester, {
  FakeGlucoseRepository? repo,
  bool cloudApi = false,
  GlucoseRange? range = _range,
  TargetPlatform platform = TargetPlatform.android,
  bool importOn = true,
  _FakeRunner? runner,
  // A phone by default: the test surface (800 wide) counts as a wide screen.
  Size size = const Size(390, 844),
  bool trendsFail = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const GlucoseListScreen()),
      GoRoute(
        path: '/glucose/range',
        name: RouterNames.glucoseRange.name,
        builder: (_, _) => const Scaffold(body: Text('range screen')),
      ),
      GoRoute(
        path: '/glucose/report',
        name: RouterNames.glucoseReport.name,
        builder: (_, _) => const GlucoseReportScreen(),
      ),
    ],
  );
  final container = ProviderContainer(
    overrides: [
      if (cloudApi)
        glucoseRepositoryProvider.overrideWith(
          (ref) => throw GlucoseCloudApiUnavailable(),
        )
      else
        glucoseRepositoryProvider.overrideWithValue(
          repo ?? FakeGlucoseRepository(),
        ),
      glucoseClockProvider.overrideWithValue(() => _now),
      selfContactProvider.overrideWithValue(null),
      glucoseRangeProvider.overrideWith(() => _Range(range)),
      glucoseDisplayUnitProvider.overrideWith(_Unit.new),
      glucoseImportOnDeviceProvider.overrideWith(() => _ImportOn(importOn)),
      glucoseImportRunnerProvider.overrideWithValue(
        runner ?? _FakeRunner(null),
      ),
      if (trendsFail)
        for (final p in TrendPeriod.values)
          glucoseTrendsProvider(p).overrideWith(() => _FailingTrends(p)),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(platform: platform),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _headerAbove(WidgetTester tester, String rowText) {
  final rowY = tester.getTopLeft(find.text(rowText)).dy;
  String? best;
  var bestY = double.negativeInfinity;
  for (final e in find.byKey(const Key('glucose-day-header')).evaluate()) {
    final y = tester.getTopLeft(find.byWidget(e.widget)).dy;
    if (y < rowY && y > bestY) {
      bestY = y;
      best = (e.widget as Text).data;
    }
  }
  return best!;
}

void main() {
  testWidgets('rows show value, tag, band, time and a source marker', (
    t,
  ) async {
    await _mount(
      t,
      repo: FakeGlucoseRepository([
        _r('a', _local(22, 7, 41), context: GlucoseContext.fasting),
        _r(
          'b',
          _local(22, 13, 5),
          value: 176,
          unit: GlucoseUnit.mgdl,
          source: GlucoseSource.appleHealth,
        ),
      ]),
    );
    expect(find.text('6.2 mmol/L'), findsOneWidget);
    // 176 mg/dL = 9.8 mmol/L, shown in the display unit.
    expect(find.text('9.8 mmol/L'), findsOneWidget);
    expect(find.text('Fasting'), findsOneWidget);
    expect(find.text('In range'), findsOneWidget);
    expect(find.text('Above'), findsOneWidget);
    expect(find.text('7:41 AM'), findsOneWidget);
    expect(find.text('Target 4.0–7.0 mmol/L'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  test('each tag has its own colour, none of them a band colour', () {
    final scheme = ThemeData().colorScheme;
    final tags = {for (final c in GlucoseContext.values) glucoseTagColor(c)};
    expect(tags, hasLength(GlucoseContext.values.length));
    for (final b in GlucoseBand.values) {
      expect(tags, isNot(contains(glucoseBandColor(b, scheme))));
    }
  });

  testWidgets('a tagged row is marked in its tag colour; untagged is not', (
    t,
  ) async {
    await _mount(
      t,
      repo: FakeGlucoseRepository([
        _r('a', _local(22, 7, 41), context: GlucoseContext.afterMeal),
        _r('b', _local(22, 9)),
      ]),
    );
    final colour = glucoseTagColor(GlucoseContext.afterMeal);
    final strip = t.widget<DecoratedBox>(
      find.byKey(const Key('glucose-tag-strip-a')),
    );
    final border =
        (strip.decoration as BoxDecoration).border! as BorderDirectional;
    expect(border.start.color, colour);
    expect(t.widget<Text>(find.text('After meal')).style?.color, colour);
    expect(find.byKey(const Key('glucose-tag-strip-b')), findsNothing);
  });

  testWidgets('groups under Today and Yesterday by the reading\'s own date', (
    t,
  ) async {
    // 23:30 on 21 Nov at -05:00 is 22 Nov in UTC but was recorded on 21 Nov.
    final travel = OffsetDateTime.tryParse('2026-11-21T23:30:00-05:00')!;
    await _mount(
      t,
      repo: FakeGlucoseRepository([
        _r('a', _local(22, 8), value: 5.1),
        _r('b', travel, value: 5.4),
      ]),
    );
    expect(_headerAbove(t, '5.1 mmol/L'), 'Today');
    expect(_headerAbove(t, '5.4 mmol/L'), 'Yesterday');
  });

  testWidgets('no range shows no band and a prompt that opens the range', (
    t,
  ) async {
    await _mount(
      t,
      range: null,
      repo: FakeGlucoseRepository([_r('a', _local(22, 8))]),
    );
    expect(find.text('In range'), findsNothing);
    await t.tap(find.text('Set your target range'));
    await t.pumpAndSettle();
    expect(find.text('range screen'), findsOneWidget);
  });

  testWidgets('empty state offers Log a reading, no import off iOS', (t) async {
    await _mount(t);
    expect(find.widgetWithText(FilledButton, 'Log a reading'), findsOneWidget);
    expect(find.text('Import from Apple Health'), findsNothing);
  });

  testWidgets('iOS empty state imports from Apple Health', (t) async {
    final runner = _FakeRunner(const GlucoseImportResult(added: 3, seen: 3));
    await _mount(t, platform: TargetPlatform.iOS, runner: runner);
    expect(find.text('Log a reading'), findsOneWidget);
    await t.tap(find.text('Import from Apple Health'));
    await t.pumpAndSettle();
    expect(runner.calls, 1);
    expect(find.text('Imported 3 readings'), findsOneWidget);
  });

  testWidgets('iOS with import off hides every import control', (t) async {
    await _mount(t, platform: TargetPlatform.iOS, importOn: false);
    expect(find.text('Import from Apple Health'), findsNothing);
    expect(find.byTooltip('Import now'), findsNothing);
  });

  testWidgets('Import now in the top bar runs the import', (t) async {
    final runner = _FakeRunner(const GlucoseImportResult(added: 1, seen: 1));
    await _mount(
      t,
      platform: TargetPlatform.iOS,
      runner: runner,
      repo: FakeGlucoseRepository([_r('a', _local(22, 8))]),
    );
    await t.tap(find.byTooltip('Import now'));
    await t.pumpAndSettle();
    expect(runner.calls, 1);
    expect(find.text('Imported 1 reading'), findsOneWidget);
  });

  testWidgets('a manual run that finds nothing explains where to look', (
    t,
  ) async {
    await _mount(
      t,
      platform: TargetPlatform.iOS,
      runner: _FakeRunner(const GlucoseImportResult()),
    );
    expect(find.textContaining('No readings found'), findsNothing);
    await t.tap(find.text('Import from Apple Health'));
    await t.pumpAndSettle();
    expect(
      find.text(
        'No readings found. If you use a meter app, check Health → Sharing → Apps → Hmm.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a gate that blocks the import says it waits for sync', (
    t,
  ) async {
    final runner = _FakeRunner(null);
    await _mount(t, platform: TargetPlatform.iOS, runner: runner);
    await t.tap(find.text('Import from Apple Health'));
    await t.pumpAndSettle();
    expect(runner.calls, 1);
    expect(
      find.text('Waiting for the first sync. Try again in a moment.'),
      findsOneWidget,
    );
    expect(find.textContaining('No readings found'), findsNothing);
  });

  testWidgets('a busy sync shows its own short message', (t) async {
    await _mount(
      t,
      platform: TargetPlatform.iOS,
      runner: _FakeRunner(
        const GlucoseImportResult(error: GlucoseImportBusy()),
      ),
    );
    await t.tap(find.text('Import from Apple Health'));
    await t.pumpAndSettle();
    expect(
      find.text('Sync in progress. Try again in a moment.'),
      findsOneWidget,
    );
    expect(find.text('Log a reading'), findsOneWidget);
  });

  testWidgets('any other import error shows a generic message', (t) async {
    await _mount(
      t,
      platform: TargetPlatform.iOS,
      runner: _FakeRunner(GlucoseImportResult(error: StateError('boom'))),
    );
    await t.tap(find.text('Import from Apple Health'));
    await t.pumpAndSettle();
    expect(find.text("Couldn't import readings."), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
  });

  testWidgets('swipe deletes with Undo, which restores the reading', (t) async {
    final repo = FakeGlucoseRepository([_r('a', _local(22, 8))]);
    await _mount(t, repo: repo);
    await t.drag(find.text('6.2 mmol/L'), const Offset(-500, 0));
    await t.pumpAndSettle();
    expect(find.text('Reading deleted'), findsOneWidget);
    expect(find.text('6.2 mmol/L'), findsNothing);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(find.text('6.2 mmol/L'), findsOneWidget);
    expect(await repo.getReading('a'), isNotNull);
  });

  testWidgets('Cloud API mode shows the not-available message', (t) async {
    await _mount(t, cloudApi: true);
    expect(
      find.textContaining("isn't available in Cloud API mode"),
      findsOneWidget,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('the top bar has a help button', (t) async {
    await _mount(t);
    expect(find.byType(HelpButton), findsOneWidget);
  });

  group('wide screens', () {
    FakeGlucoseRepository three() => FakeGlucoseRepository([
      _r('a', _local(22, 7, 41), context: GlucoseContext.fasting),
      _r('b', _local(22, 9), value: 8.4),
      _r('c', _local(21, 20), context: GlucoseContext.afterMeal),
    ]);

    const header = Key('glucose-table-header');
    const tiles = Key('glucose-summary-tiles');
    const panel = Key('glucose-summary-panel');

    Finder inRow(String text) => find.descendant(
      of: find.byType(GlucoseTableRow),
      matching: find.text(text),
    );

    testWidgets('phone keeps the rows as they are', (t) async {
      await _mount(t, size: const Size(390, 844), repo: three());
      expect(find.byType(GlucoseRow), findsNWidgets(3));
      expect(find.byKey(header), findsNothing);
      expect(find.byKey(tiles), findsNothing);
      expect(find.byKey(panel), findsNothing);
    });

    testWidgets('iPhone landscape (852x393) keeps the phone rows', (t) async {
      await _mount(t, size: const Size(852, 393), repo: three());
      expect(find.byType(GlucoseRow), findsNWidgets(3));
      expect(find.byKey(header), findsNothing);
      expect(find.byKey(tiles), findsNothing);
    });

    testWidgets('719 wide is still the phone layout', (t) async {
      await _mount(t, size: const Size(719, 1000), repo: three());
      expect(find.byType(GlucoseRow), findsNWidgets(3));
      expect(find.byKey(header), findsNothing);
    });

    testWidgets('iPad portrait: table rows and tiles, no panel', (t) async {
      await _mount(t, size: const Size(834, 1194), repo: three());
      expect(find.byKey(header), findsOneWidget);
      expect(find.byType(GlucoseTableRow), findsNWidgets(3));
      expect(find.byType(GlucoseRow), findsNothing);
      expect(find.byKey(tiles), findsOneWidget);
      expect(find.byKey(panel), findsNothing);
      expect(inRow('Fasting'), findsOneWidget);
      expect(inRow('7:41 AM'), findsOneWidget);
    });

    testWidgets('999 wide shows tiles; 1000 wide shows the panel', (t) async {
      await _mount(t, size: const Size(999, 900), repo: three());
      expect(find.byKey(tiles), findsOneWidget);
      expect(find.byKey(panel), findsNothing);
      t.view.physicalSize = const Size(1000, 900);
      await t.pumpAndSettle();
      expect(find.byKey(tiles), findsNothing);
      expect(find.byKey(panel), findsOneWidget);
    });

    testWidgets('iPad landscape: panel says so when it cannot load', (t) async {
      await _mount(
        t,
        size: const Size(1194, 834),
        repo: three(),
        trendsFail: true,
      );
      expect(
        find.descendant(
          of: find.byKey(panel),
          matching: find.text("Couldn't load readings."),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(panel),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('iPad landscape: panel switches period', (t) async {
      await _mount(t, size: const Size(1194, 834), repo: three());
      expect(find.byKey(header), findsOneWidget);
      expect(find.byKey(panel), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(panel),
          matching: find.text('Last 7 days'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('glucose-summary-period-month')));
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(panel),
          matching: find.text('Last 30 days'),
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('no target range shows a dash in the Range column', (t) async {
      await _mount(t, size: const Size(834, 1194), repo: three(), range: null);
      expect(find.byKey(const Key('glucose-table-range-a')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('glucose-table-range-a')),
          matching: find.text('—'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('large text at iPad portrait does not overflow', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _mount(t, size: const Size(834, 1194), repo: three());
      expect(find.byType(GlucoseTableRow), findsNWidgets(3));
      expect(t.takeException(), isNull);
    });

    testWidgets('empty log on a wide screen: no tiles or panel', (t) async {
      await _mount(t, size: const Size(1194, 834));
      expect(find.text('No readings in the last 90 days.'), findsOneWidget);
      expect(find.byKey(tiles), findsNothing);
      expect(find.byKey(panel), findsNothing);
    });

    testWidgets('Cloud API mode on a wide screen: message only', (t) async {
      await _mount(t, size: const Size(1194, 834), cloudApi: true);
      expect(find.byType(GlucoseCloudApiMessage), findsOneWidget);
      expect(find.byKey(panel), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('wide row: swipe deletes with Undo', (t) async {
      final repo = FakeGlucoseRepository([_r('a', _local(22, 8))]);
      await _mount(t, size: const Size(834, 1194), repo: repo);
      await t.drag(find.byType(GlucoseTableRow), const Offset(-600, 0));
      await t.pumpAndSettle();
      expect(find.text('Reading deleted'), findsOneWidget);
      expect(find.byType(GlucoseTableRow), findsNothing);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(find.byType(GlucoseTableRow), findsOneWidget);
    });

    testWidgets('wide row: long press opens the menu', (t) async {
      await _mount(
        t,
        size: const Size(834, 1194),
        repo: FakeGlucoseRepository([_r('a', _local(22, 8))]),
      );
      await t.longPress(find.byType(GlucoseTableRow));
      await t.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });
  });

  group('Report', () {
    testWidgets('Report button sits right after Trends and opens the report', (
      t,
    ) async {
      await _mount(t);
      final trends = find.byTooltip('Trends');
      final report = find.byTooltip('Report');
      expect(trends, findsOneWidget);
      expect(report, findsOneWidget);
      final tx = t.getCenter(trends).dx, rx = t.getCenter(report).dx;
      expect(rx, greaterThan(tx));
      // Nothing sits between them.
      final buttons = find.byType(HmmIconButton).evaluate().toList();
      final xs = [
        for (final e in buttons) t.getCenter(find.byWidget(e.widget)).dx,
      ];
      expect(xs.where((x) => x > tx && x < rx), isEmpty);
      await t.tap(report);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('glucose-report-sheet')), findsOneWidget);
    });

    testWidgets('Report button is hidden in Cloud API mode', (t) async {
      await _mount(t, cloudApi: true);
      expect(find.byTooltip('Report'), findsNothing);
    });

    testWidgets('the glucose list help explains the Report button', (t) async {
      await _mount(t);
      final l = AppLocalizations.of(t.element(find.byType(GlucoseListScreen)));
      final help = helpFor(HelpId.glucose, l);
      expect(
        help.entries.map((e) => e.icon),
        contains(Icons.description_outlined),
      );
    });

    testWidgets('report help lists Period, Language and Document', (t) async {
      await _mount(t);
      final l = AppLocalizations.of(t.element(find.byType(GlucoseListScreen)));
      final help = helpFor(HelpId.glucoseReport, l);
      expect(help.entries.map((e) => e.icon), [
        Icons.date_range,
        Icons.translate,
        Icons.description_outlined,
      ]);
      expect(help.entries[1].title, l.helpGlucoseReportLanguageTitle);
    });
  });
}
