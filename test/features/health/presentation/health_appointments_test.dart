import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/features/calendar/contract/calendar_errors.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/occurrence.dart';
import 'package:hmm_console/features/health/domain/health_appointment.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/presentation/screens/health_appointments_screen.dart';
import 'package:hmm_console/features/health/presentation/widgets/health_appointments_section.dart';
import 'package:hmm_console/features/health/states/health_appointments_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

final _now = DateTime.now();

HealthAppointment _a(
  String id,
  Duration fromNow, {
  HealthCase? healthCase,
  String? place,
}) {
  final start = _now.add(fromNow).toUtc();
  final t = FixedTime(start, Duration.zero);
  return HealthAppointment(
    event: CalendarEvent(
      id: id,
      title: 'Visit $id',
      start: t,
      updatedAt: DateTime.utc(2026),
      kind: EventKind.appointment,
      location: place == null ? null : AppointmentLocation(text: place),
    ),
    occurrence: Occurrence(eventId: id, originalStart: t, start: start),
    healthCase: healthCase,
  );
}

Future<List<String>> _mount(
  WidgetTester t,
  Widget home,
  Future<List<HealthAppointment>> Function() data,
) async {
  t.view.physicalSize = const Size(500, 1600);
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
      GoRoute(path: '/h', builder: (_, _) => home),
      stub('/health/appointments'),
      stub('/calendar/event/new'),
      stub('/calendar/event/:id'),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [healthAppointmentsProvider.overrideWith((ref) => data())],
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
  body: SingleChildScrollView(child: HealthAppointmentsSection()),
);

void main() {
  testWidgets('hub: the next 3, soonest first; All and New', (t) async {
    final visited = await _mount(
      t,
      _section,
      () async => [
        _a('past', const Duration(days: -3)),
        _a('d5', const Duration(days: 5)),
        _a('d1', const Duration(days: 1)),
        _a('d9', const Duration(days: 9)),
        _a('d3', const Duration(days: 3)),
      ],
    );
    expect(find.text('Visit past'), findsNothing);
    expect(find.text('Visit d9'), findsNothing);
    double y(String s) => t.getTopLeft(find.text(s)).dy;
    expect(y('Visit d1'), lessThan(y('Visit d3')));
    expect(y('Visit d3'), lessThan(y('Visit d5')));
    await t.tap(find.byKey(const Key('health-appointments-all')));
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('stub'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-appointments-new')));
    await t.pumpAndSettle();
    expect(visited, [
      '/health/appointments',
      '/calendar/event/new?kind=appointment',
    ]);
  });

  testWidgets('hub: tapping a row opens that occurrence', (t) async {
    final a = _a('d1', const Duration(days: 1), place: '1 Main St');
    final visited = await _mount(t, _section, () async => [a]);
    expect(find.textContaining('1 Main St'), findsOneWidget);
    await t.tap(find.text('Visit d1'));
    await t.pumpAndSettle();
    expect(visited, [
      '/calendar/event/d1?at=${Uri.encodeQueryComponent(a.occurrence.originalStart.wireKey)}',
    ]);
  });

  testWidgets('hub: nothing upcoming shows the empty row', (t) async {
    await _mount(t, _section, () async => [_a('p', const Duration(days: -1))]);
    expect(find.byKey(const Key('health-appointments-empty')), findsOneWidget);
  });

  testWidgets('hub: Cloud API mode says unavailable', (t) async {
    await _mount(t, _section, () async => throw CalendarCloudApiUnavailable());
    expect(
      find.byKey(const Key('health-appointments-unavailable')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('health-appointments-new')), findsNothing);
  });

  testWidgets('screen: upcoming first, then past newest first, with case', (
    t,
  ) async {
    final exam = HealthCase(
      id: 7,
      title: 'Annual exam 2026',
      date: DateTime(2026),
    );
    await _mount(
      t,
      const HealthAppointmentsScreen(),
      () async => [
        _a('p2', const Duration(days: -20)),
        _a('p1', const Duration(days: -2), healthCase: exam),
        _a('u1', const Duration(days: 4)),
      ],
    );
    double y(String s) => t.getTopLeft(find.text(s)).dy;
    expect(y('Visit u1'), lessThan(y('Visit p1')));
    expect(y('Visit p1'), lessThan(y('Visit p2')));
    expect(find.textContaining('Annual exam 2026'), findsOneWidget);
  });

  testWidgets('a video appointment row shows a camera', (t) async {
    final a = _a('v', const Duration(days: 1));
    final video = HealthAppointment(
      event: a.event.copyWith(appointmentMode: AppointmentMode.video),
      occurrence: a.occurrence,
    );
    await _mount(t, _section, () async => [video]);
    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
  });

  group('wide screens', () {
    Future<void> sized(WidgetTester t, Size size) async {
      await _mount(
        t,
        const HealthAppointmentsScreen(),
        () async => [_a('a1', const Duration(days: 2))],
      );
      t.view.physicalSize = size;
      await t.pumpAndSettle();
    }

    testWidgets('phone keeps the full-width list', (t) async {
      await sized(t, const Size(390, 844));
      expect(find.byKey(const Key('wide-column')), findsNothing);
    });

    testWidgets('iPad uses a centred 720 column', (t) async {
      await sized(t, const Size(1194, 834));
      final box = find.byKey(const Key('wide-column'));
      expect(t.getSize(box).width, 720);
    });
  });
}
