import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/calendar/contract/i_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/notifications/local_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_plan.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_sync.dart';
import 'package:hmm_console/features/calendar/presentation/screens/event_edit_screen.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
import 'package:hmm_console/features/calendar/states/remind_on_device_provider.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_calendar_repository.dart';

class _Mode extends DataModeNotifier {
  @override
  DataMode build() => DataMode.local;
}

class _Scheduler implements IReminderScheduler {
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> reschedule(List<PlannedReminder> upcoming) async {}
  @override
  Future<bool> requestPermission() async => true;
}

class _NoSync extends ReminderSync {
  _NoSync()
    : super(
        repository: () => throw StateError('unused'),
        scheduler: _Scheduler(),
        permissionGranted: () async => true,
        remindOnDevice: () => false,
        permissionAsked: () async => true,
        askPermissionOnce: () async => null,
        onPermissionChecked: (_) {},
        observeLifecycle: false,
      );
  @override
  void trigger() {}
}

class _Contacts extends ContactsState {
  _Contacts(this._list);
  final List<Contact> _list;
  @override
  Future<List<Contact>> build() async => _list;
}

Future<FakeCalendarRepository> _pumpEditor(
  WidgetTester t, {
  List<Contact> contacts = const [],
  CalendarEvent? event,
}) async {
  t.view.physicalSize = const Size(390, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeCalendarRepository();
  if (event != null) repo.seed(event);
  final c = ProviderContainer(
    overrides: [
      dataModeProvider.overrideWith(_Mode.new),
      localCalendarRepositoryProvider.overrideWithValue(repo),
      deviceShortestSideProvider.overrideWith(
        () => DeviceShortestSideNotifier(390),
      ),
      reminderSchedulerProvider.overrideWithValue(_Scheduler()),
      reminderSyncProvider.overrideWithValue(_NoSync()),
      contactsStateProvider.overrideWith(() => _Contacts(contacts)),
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
        home: EventEditScreen(
          eventId: event?.id,
          day: event == null ? DateTime(2030, 1, 15) : null,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

Future<void> _appointment(WidgetTester t) async {
  await t.tap(find.text('Appointment'));
  await t.pumpAndSettle();
}

Future<void> _titleAndSave(WidgetTester t, String title) async {
  await t.enterText(find.byKey(const Key('calendar-edit-title')), title);
  await t.pump();
  await t.tap(find.text('Save'));
  await t.pumpAndSettle();
}

Future<void> _mode(WidgetTester t, String mode) async {
  await t.tap(find.byKey(Key('appointment-mode-$mode')));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Video shows the meeting fields; Phone hides the place', (
    t,
  ) async {
    await _pumpEditor(t);
    await _appointment(t);
    expect(find.byKey(const Key('calendar-edit-location')), findsOneWidget);
    await _mode(t, 'video');
    expect(find.byKey(const Key('appointment-meeting-link')), findsOneWidget);
    expect(find.byKey(const Key('appointment-meeting-note')), findsOneWidget);
    expect(find.byKey(const Key('calendar-edit-location')), findsNothing);
    await _mode(t, 'phone');
    expect(find.byKey(const Key('appointment-meeting-link')), findsNothing);
    expect(find.byKey(const Key('calendar-edit-location')), findsNothing);
  });

  testWidgets('a typed link survives switching away and back; In person '
      'drops it on save', (t) async {
    final repo = await _pumpEditor(t);
    await _appointment(t);
    await _mode(t, 'video');
    await t.enterText(
      find.byKey(const Key('appointment-meeting-link')),
      'https://zoom.us/j/9',
    );
    await t.pump();
    await _mode(t, 'inPerson');
    await _mode(t, 'video');
    expect(find.text('https://zoom.us/j/9'), findsOneWidget);
    await _mode(t, 'inPerson');
    await _titleAndSave(t, 'Visit');
    final e = repo.events.values.single;
    expect(e.appointmentMode, AppointmentMode.inPerson);
    expect(e.meeting, isNull);
  });

  testWidgets('Where inside and Arrive early are saved', (t) async {
    final repo = await _pumpEditor(t);
    await _appointment(t);
    await t.enterText(
      find.byKey(const Key('calendar-edit-location')),
      '1 Hospital Rd',
    );
    await t.enterText(
      find.byKey(const Key('appointment-where-inside')),
      'Building B, Room 312',
    );
    await t.tap(find.byKey(const Key('appointment-arrive-early')));
    await t.pumpAndSettle();
    await t.tap(find.text('15 min').last);
    await t.pumpAndSettle();
    await _titleAndSave(t, 'Clinic');
    final loc = repo.events.values.single.location!;
    expect(loc.detail, 'Building B, Room 312');
    expect(loc.arriveEarlyMinutes, 15);
  });

  testWidgets('a video appointment is saved with its link and note', (t) async {
    final repo = await _pumpEditor(t);
    await _appointment(t);
    await _mode(t, 'video');
    await t.enterText(
      find.byKey(const Key('appointment-meeting-link')),
      'https://zoom.us/j/9',
    );
    await t.enterText(
      find.byKey(const Key('appointment-meeting-note')),
      'Passcode 42',
    );
    await _titleAndSave(t, 'Video visit');
    final e = repo.events.values.single;
    expect(e.appointmentMode, AppointmentMode.video);
    expect(e.meeting?.link, 'https://zoom.us/j/9');
    expect(e.meeting?.note, 'Passcode 42');
    expect(e.location, isNull);
  });
}
