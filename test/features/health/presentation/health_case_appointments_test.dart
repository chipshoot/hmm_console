import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/occurrence.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_appointment.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/presentation/screens/health_case_screen.dart';
import 'package:hmm_console/features/health/states/health_appointments_state.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Cases implements IHealthCaseRepository {
  @override
  Future<List<HealthCase>> listCases() async => [_exam];
  @override
  Future<HealthCase?> getCase(int id) async => id == 7 ? _exam : null;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

final _exam = HealthCase(
  id: 7,
  title: 'Annual exam 2026',
  date: DateTime(2026, 3, 14),
);
final _now = DateTime.now();

HealthAppointment _a(String id, Duration d, {HealthCase? c}) {
  final start = _now.add(d).toUtc();
  final t = FixedTime(start, Duration.zero);
  return HealthAppointment(
    event: CalendarEvent(
      id: id,
      title: 'Visit $id',
      start: t,
      updatedAt: DateTime.utc(2026),
      kind: EventKind.appointment,
    ),
    occurrence: Occurrence(eventId: id, originalStart: t, start: start),
    healthCase: c,
  );
}

void main() {
  testWidgets('the case lists its appointments; New links the case', (t) async {
    t.view.physicalSize = const Size(500, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final visited = <String>[];
    final router = GoRouter(
      initialLocation: '/health/cases/7',
      routes: [
        GoRoute(
          path: '/health/cases/:id',
          builder: (_, s) =>
              HealthCaseScreen(caseId: int.parse(s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/calendar/event/new',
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
          healthCaseRepositoryModeProvider.overrideWithValue(_Cases()),
          attachedNotesProvider.overrideWith((ref, id) async => const []),
          healthAppointmentsProvider.overrideWith(
            (ref) async => [
              _a('past', const Duration(days: -5), c: _exam),
              _a('next', const Duration(days: 2), c: _exam),
              _a('other', const Duration(days: 1)),
            ],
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
    expect(find.text('Visit other'), findsNothing);
    final next = t.getTopLeft(find.text('Visit next')).dy;
    final past = t.getTopLeft(find.text('Visit past')).dy;
    expect(next, lessThan(past));
    await t.tap(find.byKey(const Key('health-case-new-appointment')));
    await t.pumpAndSettle();
    expect(visited, ['/calendar/event/new?kind=appointment&case=7']);
  });
}
