import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/calendar/contract/i_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/notifications/local_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_plan.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_sync.dart';
import 'package:hmm_console/features/calendar/presentation/appointment_sheet_scan.dart';
import 'package:hmm_console/features/calendar/presentation/screens/event_edit_screen.dart';
import 'package:hmm_console/features/doc_scan/domain/appointments/appointment_sheet_type.dart';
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

Future<FakeCalendarRepository> _pump(
  WidgetTester t,
  AppointmentSheetDraft? draft,
) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeCalendarRepository();
  final c = ProviderContainer(
    overrides: [
      dataModeProvider.overrideWith(_Mode.new),
      localCalendarRepositoryProvider.overrideWithValue(repo),
      deviceShortestSideProvider.overrideWith(
        () => DeviceShortestSideNotifier(390),
      ),
      reminderSchedulerProvider.overrideWithValue(_Scheduler()),
      reminderSyncProvider.overrideWithValue(_NoSync()),
      contactsStateProvider.overrideWith(() => _Contacts(const [])),
      appointmentSheetScanProvider.overrideWithValue((_) async => draft),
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
        home: EventEditScreen(day: DateTime(2030, 1, 15)),
      ),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Appointment'));
  await t.pumpAndSettle();
  return repo;
}

final _sheet = AppointmentSheetDraft(
  start: DateTime(2030, 3, 14, 9, 30),
  title: 'Fracture Clinic',
  doctor: 'Dr. Sarah Wong',
  phone: '(416) 555-0100',
  address: '1 Hospital Rd, Toronto ON M5G 1X5',
  whereInside: 'Building B, Room 312',
  arriveEarlyMinutes: 15,
  instructions: 'Do not eat after midnight.',
);

void main() {
  testWidgets('a scan fills the empty fields and says how many', (t) async {
    final repo = await _pump(t, _sheet);
    await t.tap(find.byKey(const Key('appointment-scan-sheet')));
    await t.pumpAndSettle();
    expect(find.textContaining('8'), findsWidgets);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final e = repo.events.values.single;
    expect(e.title, 'Fracture Clinic');
    expect(e.contact?.name, 'Dr. Sarah Wong');
    expect(e.contact?.phone, '(416) 555-0100');
    expect(e.location?.text, '1 Hospital Rd, Toronto ON M5G 1X5');
    expect(e.location?.detail, 'Building B, Room 312');
    expect(e.location?.arriveEarlyMinutes, 15);
    expect(e.notes, contains('Do not eat after midnight.'));
  });

  testWidgets('a field already typed is kept', (t) async {
    final repo = await _pump(t, _sheet);
    await t.enterText(find.byKey(const Key('calendar-edit-title')), 'Knee');
    await t.pump();
    await t.tap(find.byKey(const Key('appointment-scan-sheet')));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(repo.events.values.single.title, 'Knee');
  });

  testWidgets('nothing read: a message, and the form is unchanged', (t) async {
    final repo = await _pump(t, const AppointmentSheetDraft());
    await t.tap(find.byKey(const Key('appointment-scan-sheet')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't read the sheet"), findsOneWidget);
    await t.enterText(find.byKey(const Key('calendar-edit-title')), 'X');
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(repo.events.values.single.location, isNull);
  });
}
