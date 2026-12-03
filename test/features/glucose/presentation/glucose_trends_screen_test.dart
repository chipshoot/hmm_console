import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/help/help_button.dart';
import 'package:hmm_console/core/navigation/route_names.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/presentation/screens/glucose_list_screen.dart';
import 'package:hmm_console/features/glucose/presentation/screens/glucose_trends_screen.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_row.dart';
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

class _ImportOff extends GlucoseImportOnDeviceNotifier {
  @override
  bool build() => false;
}

var _n = 0;

GlucoseReading _r(int m, int d, num v, [GlucoseContext? c]) => GlucoseReading(
  id: 'r${_n++}',
  takenAt: OffsetDateTime(DateTime.utc(2026, m, d, 8), Duration.zero),
  glucose: GlucoseValue(v, GlucoseUnit.mmoll),
  context: c,
);

const _range = GlucoseRange(low: 4, high: 7, unit: GlucoseUnit.mmoll);

Future<void> _mount(
  WidgetTester t,
  List<GlucoseReading> readings, {
  GlucoseRange? range = _range,
  TargetPlatform platform = TargetPlatform.android,
  String start = '/glucose/trends',
}) async {
  t.view.physicalSize = const Size(420, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(
        path: '/glucose',
        builder: (_, _) => const GlucoseListScreen(),
        routes: [
          GoRoute(
            path: 'trends',
            name: RouterNames.glucoseTrends.name,
            builder: (_, _) => const GlucoseTrendsScreen(),
          ),
          GoRoute(
            path: 'range',
            name: RouterNames.glucoseRange.name,
            builder: (_, _) => const Scaffold(body: Text('range screen')),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        glucoseRepositoryProvider.overrideWithValue(
          FakeGlucoseRepository(readings),
        ),
        glucoseClockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 10)),
        glucoseRangeProvider.overrideWith(() => _Range(range)),
        glucoseDisplayUnitProvider.overrideWith(_Unit.new),
        glucoseImportOnDeviceProvider.overrideWith(_ImportOff.new),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(platform: platform),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('opens on 1M with a summary', (t) async {
    await _mount(t, [_r(11, 20, 6.0), _r(11, 28, 7.0)]);
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('vs previous 30'), findsOneWidget);
    expect(find.text('Average'), findsOneWidget);
    expect(find.text('6.5 mmol/L'), findsOneWidget);
    expect(find.text('Readings'), findsOneWidget);
    expect(find.byKey(const Key('glucose-trends-chart')), findsOneWidget);
  });

  testWidgets('period buttons switch the window', (t) async {
    await _mount(t, [_r(12, 1, 6.0)]);
    await t.tap(find.byKey(const Key('glucose-trends-period-week')));
    await t.pumpAndSettle();
    expect(find.text('Last 7 days'), findsOneWidget);
  });

  testWidgets('changes show direction and amount', (t) async {
    await _mount(t, [_r(11, 20, 6.4), _r(10, 20, 6.8)]);
    expect(
      find.descendant(
        of: find.byKey(const Key('glucose-trends-change-average')),
        matching: find.text('▼ 0.4'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no previous readings shows a dash', (t) async {
    await _mount(t, [_r(11, 20, 6.4)]);
    expect(
      find.descendant(
        of: find.byKey(const Key('glucose-trends-change-average')),
        matching: find.text('—'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('per-tag rows in tag order and colour', (t) async {
    await _mount(t, [
      _r(11, 20, 9.0, GlucoseContext.afterMeal),
      _r(11, 21, 6.0, GlucoseContext.fasting),
    ]);
    final fasting = find.text('Fasting avg');
    final after = find.text('After meal avg');
    expect(fasting, findsOneWidget);
    expect(after, findsOneWidget);
    expect(t.getTopLeft(fasting).dy, lessThan(t.getTopLeft(after).dy));
    expect(
      t.widget<Text>(fasting).style?.color,
      glucoseTagColor(GlucoseContext.fasting),
    );
  });

  testWidgets('no range shows a link that opens the range screen', (t) async {
    await _mount(t, [_r(11, 20, 6.0)], range: null);
    await t.tap(find.byKey(const Key('glucose-trends-set-range')));
    await t.pumpAndSettle();
    expect(find.text('range screen'), findsOneWidget);
  });

  testWidgets('empty period', (t) async {
    await _mount(t, const []);
    expect(find.text('No readings in this period'), findsOneWidget);
    expect(find.text('Average'), findsNothing);
  });

  testWidgets('All has no comparison', (t) async {
    await _mount(t, [_r(3, 1, 6.0), _r(12, 1, 7.0)]);
    await t.tap(find.byKey(const Key('glucose-trends-period-all')));
    await t.pumpAndSettle();
    expect(find.textContaining('All readings · since'), findsOneWidget);
    expect(find.textContaining('vs previous'), findsNothing);
    expect(find.text('Average'), findsOneWidget);
  });

  testWidgets('iOS uses the sliding segmented control', (t) async {
    await _mount(t, [_r(12, 1, 6.0)], platform: TargetPlatform.iOS);
    expect(
      find.byType(CupertinoSlidingSegmentedControl<TrendPeriod>),
      findsOneWidget,
    );
  });

  testWidgets('list top bar opens trends', (t) async {
    await _mount(t, [_r(12, 1, 6.0)], start: '/glucose');
    await t.tap(find.byTooltip('Trends'));
    await t.pumpAndSettle();
    expect(find.byType(GlucoseTrendsScreen), findsOneWidget);
  });

  testWidgets('has a help button', (t) async {
    await _mount(t, [_r(12, 1, 6.0)]);
    expect(find.byType(HelpButton), findsOneWidget);
  });
}
