import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/occurrence.dart';
import 'package:hmm_console/features/calendar/presentation/widgets/agenda_row.dart';
import 'package:hmm_console/features/calendar/states/calendar_view_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

CalendarEvent _ev({EventKind kind = EventKind.appointment, String? location}) =>
    CalendarEvent(
      id: 'a',
      title: 'Dentist',
      start: const FloatingTime(2030, 1, 15, 10, 30),
      kind: kind,
      location: location == null ? null : AppointmentLocation(text: location),
      updatedAt: DateTime.utc(2020),
    );

Future<void> _pumpRow(WidgetTester t, CalendarEvent e) async {
  final o = Occurrence(
    eventId: e.id,
    originalStart: e.start,
    start: DateTime(2030, 1, 15, 10, 30),
  );
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: AgendaRow(
          item: AgendaItem(e, o),
          onTap: () {},
          onDone: () {},
          onSkip: () {},
          onMenu: () {},
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('agenda row shows an appointment location on one line', (
    t,
  ) async {
    await _pumpRow(t, _ev(location: 'Dr Lee Dental, 123 Main St'));
    final text = t.widget<Text>(find.text('Dr Lee Dental, 123 Main St'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('a general event shows no location line', (t) async {
    await _pumpRow(t, _ev(kind: EventKind.general, location: 'Somewhere'));
    expect(find.text('Somewhere'), findsNothing);
  });
}
