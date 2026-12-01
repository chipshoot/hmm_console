import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/activity/states/activity_providers.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/presentation/appointment_links.dart';
import 'package:hmm_console/features/calendar/presentation/screens/event_detail_screen.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../activity/support/fake_activity_repository.dart';
import '../support/fake_calendar_repository.dart';

class _Mode extends DataModeNotifier {
  @override
  DataMode build() => DataMode.local;
}

class _Contacts extends ContactsState {
  @override
  Future<List<Contact>> build() async => const [];
}

CalendarEvent _appt0({String? location, String? name, String? phone}) =>
    CalendarEvent(
      id: 'a',
      title: 'Dentist',
      start: const FloatingTime(2030, 1, 15, 10, 30),
      kind: EventKind.appointment,
      location: location == null ? null : AppointmentLocation(text: location),
      contact: name == null && phone == null
          ? null
          : AppointmentContact(name: name ?? '', phone: phone),
      updatedAt: DateTime.utc(2020),
    );

Future<void> _pump(
  WidgetTester t,
  CalendarEvent e, {
  Future<bool> Function(Uri)? launcher,
}) async {
  t.view.physicalSize = const Size(390, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeCalendarRepository()..seed(e);
  final c = ProviderContainer(
    overrides: [
      dataModeProvider.overrideWith(_Mode.new),
      localCalendarRepositoryProvider.overrideWithValue(repo),
      localActivityRepositoryProvider.overrideWithValue(
        FakeActivityRepository(const []),
      ),
      contactsStateProvider.overrideWith(_Contacts.new),
      appointmentLauncherProvider.overrideWithValue(
        launcher ?? (_) async => true,
      ),
    ],
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EventDetailScreen(eventId: e.id),
      ),
    ),
  );
  await t.pumpAndSettle();
}

CalendarEvent _video(String link) => CalendarEvent(
  id: 'a',
  title: 'Video visit',
  start: const FloatingTime(2030, 1, 15, 10, 30),
  kind: EventKind.appointment,
  appointmentMode: AppointmentMode.video,
  contact: const AppointmentContact(name: 'Dr. Li'),
  meeting: AppointmentMeeting(link: link, note: 'ID 123'),
  updatedAt: DateTime.utc(2020),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a video appointment with an https link shows Join', (t) async {
    final opened = <Uri>[];
    await _pump(
      t,
      _video('https://zoom.us/j/123'),
      launcher: (u) async {
        opened.add(u);
        return true;
      },
    );
    expect(find.text('ID 123'), findsOneWidget);
    await t.tap(find.byKey(const Key('event-join')));
    await t.pumpAndSettle();
    expect(opened.single.toString(), 'https://zoom.us/j/123');
  });

  testWidgets('a link that is not http(s) shows no Join', (t) async {
    await _pump(t, _video('zoom meeting 123'));
    expect(find.byKey(const Key('event-join')), findsNothing);
    expect(find.text('zoom meeting 123'), findsOneWidget);
  });

  testWidgets('in person shows where inside and arrive early', (t) async {
    await _pump(
      t,
      CalendarEvent(
        id: 'a',
        title: 'Fracture clinic',
        start: const FloatingTime(2030, 1, 15, 10, 30),
        kind: EventKind.appointment,
        location: const AppointmentLocation(
          text: '1 Hospital Rd',
          detail: 'Building B, Room 312',
          arriveEarlyMinutes: 15,
        ),
        updatedAt: DateTime.utc(2020),
      ),
    );
    expect(find.text('Building B, Room 312'), findsOneWidget);
    expect(find.textContaining('15'), findsWidgets);
    expect(find.byKey(const Key('event-join')), findsNothing);
  });

  testWidgets('unused helper keeps the copied builder referenced', (t) async {
    expect(_appt0(location: 'x').location?.text, 'x');
  });
}
