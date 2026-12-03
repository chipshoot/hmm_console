import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/features/glucose/contract/glucose_errors.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_report.dart';
import 'package:hmm_console/features/glucose/domain/glucose_trends.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/presentation/screens/glucose_report_screen.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_cloud_api_message.dart';
import 'package:hmm_console/features/glucose/presentation/widgets/glucose_trend_widgets.dart';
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

GlucoseReading _r(
  String id,
  DateTime wall,
  num v, {
  GlucoseContext? c,
  bool draft = false,
}) => GlucoseReading(
  id: id,
  takenAt: OffsetDateTime(wall, Duration.zero),
  glucose: GlucoseValue(v, GlucoseUnit.mmoll),
  context: c,
  draft: draft,
);

const _range = GlucoseRange(low: 4.0, high: 7.0, unit: GlucoseUnit.mmoll);
final _today = DateTime(2026, 12, 3, 10);
final _me = Contact(
  id: 'me',
  contactType: ContactType.person,
  firstName: 'Alex',
  lastName: 'Chen',
  isSelf: true,
);

final _three = [
  _r('a', DateTime.utc(2026, 11, 20, 8), 3.9, c: GlucoseContext.fasting),
  _r('b', DateTime.utc(2026, 11, 28, 13), 8.6, c: GlucoseContext.afterMeal),
  _r('c', DateTime.utc(2026, 12, 2, 7), 6.1, c: GlucoseContext.fasting),
];

Future<GoRouter> _mount(
  WidgetTester t,
  List<GlucoseReading> readings, {
  GlucoseRange? range = _range,
  Contact? self,
  Size size = const Size(390, 844),
  ThemeData? theme,
  TrendWindow? window,
  bool cloudApi = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: '/report',
    routes: [
      GoRoute(
        path: '/report',
        builder: (_, _) => GlucoseReportScreen(initialWindow: window),
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        if (cloudApi)
          glucoseRepositoryProvider.overrideWith(
            (ref) => throw GlucoseCloudApiUnavailable(),
          )
        else
          glucoseRepositoryProvider.overrideWithValue(
            FakeGlucoseRepository(readings),
          ),
        glucoseClockProvider.overrideWithValue(() => _today),
        glucoseRangeProvider.overrideWith(() => _Range(range)),
        glucoseDisplayUnitProvider.overrideWith(_Unit.new),
        selfContactProvider.overrideWithValue(self),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: theme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return router;
}

String _periodText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('glucose-report-period'))).data!;

Finder _inSheet(Finder f) => find.descendant(
  of: find.byKey(const Key('glucose-report-sheet')),
  matching: f,
);

void main() {
  testWidgets('opens on 1 month', (t) async {
    await _mount(t, _three);
    expect(_periodText(t), contains('(30 days)'));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SegmentedButton &&
            w.selected.length == 1 &&
            w.selected.first == GlucoseReportPreset.month,
      ),
      findsOneWidget,
    );
  });

  testWidgets('2 weeks and 3 months change the period', (t) async {
    await _mount(t, _three);
    await t.tap(find.byKey(const Key('glucose-report-period-twoWeeks')));
    await t.pumpAndSettle();
    expect(_periodText(t), contains('(14 days)'));
    await t.tap(find.byKey(const Key('glucose-report-period-quarter')));
    await t.pumpAndSettle();
    expect(_periodText(t), contains('(91 days)'));
  });

  testWidgets('header shows name, unit and target', (t) async {
    await _mount(t, _three, self: _me);
    expect(find.byKey(const Key('glucose-report-name')), findsOneWidget);
    expect(find.text(_me.displayName), findsOneWidget);
    expect(find.text('Unit: mmol/L'), findsOneWidget);
    expect(find.text('Target range: 4.0–7.0 mmol/L'), findsOneWidget);
  });

  testWidgets('no me contact: no name line', (t) async {
    await _mount(t, _three);
    expect(find.byKey(const Key('glucose-report-name')), findsNothing);
  });

  testWidgets('summary and rows', (t) async {
    await _mount(t, _three, size: const Size(390, 1600));
    final summary = find.byKey(const Key('glucose-report-summary'));
    expect(
      find.descendant(of: summary, matching: find.text('3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.text('3.9')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.text('8.6')),
      findsOneWidget,
    );
    double y(String id) =>
        t.getTopLeft(find.byKey(Key('glucose-report-row-$id'))).dy;
    expect(y('c'), lessThan(y('b')));
    expect(y('b'), lessThan(y('a')));
  });

  testWidgets('nothing in the sheet reacts to touch', (t) async {
    final router = await _mount(t, _three, size: const Size(390, 1600));
    expect(_inSheet(find.byType(InkWell)), findsNothing);
    expect(_inSheet(find.byType(GestureDetector)), findsNothing);
    expect(_inSheet(find.byType(Dismissible)), findsNothing);
    await t.tap(find.byKey(const Key('glucose-report-row-c')));
    await t.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/report',
    );
  });

  testWidgets('chart is not interactive', (t) async {
    await _mount(t, _three);
    final chart = t.widget<GlucoseTrendChart>(
      find.descendant(
        of: find.byKey(const Key('glucose-report-chart')),
        matching: find.byType(GlucoseTrendChart),
      ),
    );
    expect(chart.interactive, isFalse);
  });

  testWidgets('no range: Range column shows — and no band line', (t) async {
    await _mount(t, _three, range: null, size: const Size(390, 1600));
    expect(find.text('No target range set'), findsOneWidget);
    expect(find.textContaining('Below '), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('glucose-report-row-c')),
        matching: find.text('—'),
      ),
      findsWidgets,
    );
  });

  testWidgets('empty period', (t) async {
    await _mount(t, const []);
    expect(find.byKey(const Key('glucose-report-empty')), findsOneWidget);
    expect(find.byKey(const Key('glucose-report-chart')), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'glucose-report-row-',
            ),
      ),
      findsNothing,
    );
  });

  testWidgets('drafts never appear', (t) async {
    await _mount(t, [
      ..._three,
      _r('d', DateTime.utc(2026, 12, 3, 8), 5.0, draft: true),
    ]);
    expect(find.byKey(const Key('glucose-report-row-d')), findsNothing);
  });

  testWidgets('dark mode keeps a white sheet', (t) async {
    await _mount(t, _three, theme: ThemeData(brightness: Brightness.dark));
    final sheet = t.widget<DecoratedBox>(
      find.byKey(const Key('glucose-report-sheet')),
    );
    expect((sheet.decoration as BoxDecoration).color, Colors.white);
    final title = t.widget<RichText>(
      find.descendant(
        of: find.byKey(const Key('glucose-report-title')),
        matching: find.byType(RichText),
      ),
    );
    expect(title.text.style!.color!.computeLuminance(), lessThan(0.3));
  });

  testWidgets('large text does not overflow', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(t, [
      ..._three,
      _r(
        'd',
        DateTime.utc(2026, 12, 1, 22),
        12.4,
        c: GlucoseContext.beforeMeal,
      ),
      _r('e', DateTime.utc(2026, 11, 30, 21), 5.2, c: GlucoseContext.bedtime),
    ], self: _me);
    expect(t.takeException(), isNull);
  });

  testWidgets('at 1.5x text a long time stays on one line', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(t, [
      _r('late', DateTime.utc(2026, 12, 2, 22, 45), 12.4),
    ], size: const Size(390, 1600));
    final time = find.descendant(
      of: find.byKey(const Key('glucose-report-row-late')),
      matching: find.text('10:45 PM'),
    );
    expect(time, findsOneWidget);
    final p = t.renderObject<RenderParagraph>(time);
    final boxes = p.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 8),
    );
    expect({for (final b in boxes) b.top.round()}, hasLength(1));
  });

  testWidgets('a year of readings builds only visible rows', (t) async {
    final many = [
      for (var i = 0; i < 2000; i++)
        _r(
          'm$i',
          DateTime.utc(2026, 12, 3, 6).subtract(Duration(hours: 4 * i + 1)),
          5 + (i % 30) / 10,
        ),
    ];
    final year = customReportWindow(
      DateTime(2025, 12, 4),
      DateTime(2026, 12, 3),
      _today,
    );
    await _mount(t, many, window: year);
    expect(_periodText(t), contains('(365 days)'));
    final built = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('glucose-report-row-'),
    );
    expect(built.evaluate().length, lessThan(100));
  });

  testWidgets('iPad: sheet is centred and at most 720 wide', (t) async {
    await _mount(t, _three, size: const Size(1194, 834));
    final sheet = find.byKey(const Key('glucose-report-sheet'));
    expect(t.getSize(sheet).width, lessThanOrEqualTo(720));
    expect(t.getCenter(sheet).dx, closeTo(597, 1));
  });

  testWidgets('Cloud API mode shows the unavailable message', (t) async {
    await _mount(t, const [], cloudApi: true);
    expect(find.byType(GlucoseCloudApiMessage), findsOneWidget);
  });
}
