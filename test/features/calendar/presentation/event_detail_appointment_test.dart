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

CalendarEvent _appt({String? location, String? name, String? phone}) =>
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('location row opens maps; call and message launch', (t) async {
    final launched = <Uri>[];
    await _pump(
      t,
      _appt(location: 'Clinic', name: 'Dr Lee', phone: '555'),
      launcher: (u) async {
        launched.add(u);
        return true;
      },
    );
    expect(find.text('Clinic'), findsOneWidget);
    expect(find.text('Dr Lee'), findsOneWidget);
    await t.tap(find.byKey(const Key('calendar-location')));
    await t.tap(find.byKey(const Key('calendar-contact-call')));
    await t.tap(find.byKey(const Key('calendar-contact-message')));
    await t.pump();
    expect(launched.map((u) => u.toString()), [
      'geo:0,0?q=Clinic',
      'tel:555',
      'sms:555',
    ]);
  });

  testWidgets('no phone: no call or message buttons', (t) async {
    await _pump(t, _appt(name: 'Dr Lee'));
    expect(find.byKey(const Key('calendar-contact')), findsOneWidget);
    expect(find.byKey(const Key('calendar-contact-call')), findsNothing);
    expect(find.byKey(const Key('calendar-contact-message')), findsNothing);
  });

  testWidgets('no location and no contact: neither row', (t) async {
    await _pump(t, _appt());
    expect(find.byKey(const Key('calendar-location')), findsNothing);
    expect(find.byKey(const Key('calendar-contact')), findsNothing);
  });

  testWidgets('failed launch shows a message', (t) async {
    await _pump(t, _appt(location: 'Clinic'), launcher: (_) async => false);
    await t.tap(find.byKey(const Key('calendar-location')));
    await t.pump();
    expect(find.text("Couldn't open that on this device"), findsOneWidget);
  });

  testWidgets('a throwing launch shows a message', (t) async {
    await _pump(
      t,
      _appt(location: 'Clinic'),
      launcher: (_) async => throw Exception('no app'),
    );
    await t.tap(find.byKey(const Key('calendar-location')));
    await t.pump();
    expect(find.text("Couldn't open that on this device"), findsOneWidget);
  });
}
