import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/calendar/contract/dated_note.dart';
import 'package:hmm_console/features/calendar/contract/i_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/linked_event.dart';
import 'package:hmm_console/features/calendar/notifications/local_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_plan.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_sync.dart';
import 'package:hmm_console/features/calendar/presentation/screens/event_edit_screen.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
import 'package:hmm_console/features/calendar/states/calendar_view_state.dart';
import 'package:hmm_console/features/calendar/states/remind_on_device_provider.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';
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

Contact _contact(String id, String name, {String? phone, String? address}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: name,
      phones: [if (phone != null) ContactPhone(label: 'work', number: phone)],
      addresses: [
        if (address != null) ContactAddress(label: 'work', value: address),
      ],
    );

CalendarEvent _linkedBirthday() => CalendarEvent(
  id: 'l',
  title: 'stored title',
  start: const AllDay(2030, 3, 5),
  rrule: 'RSCALE=GREGORIAN;FREQ=YEARLY;SKIP=BACKWARD',
  owner: const EventOwner(subsystem: 'contacts', noteUuid: 'c1'),
  source: EventSource.subsystem,
  extraFields: {
    'linked': linkedToJson(LinkedKind.birthday, {'name': 'Ann'}),
  },
  updatedAt: DateTime.utc(2020),
);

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

Future<void> _choose(WidgetTester t, String name) async {
  await t.tap(find.byKey(const Key('calendar-edit-choose-contact')));
  await t.pumpAndSettle();
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('type control shows the appointment rows', (t) async {
    await _pumpEditor(t);
    expect(find.byKey(const Key('calendar-edit-kind')), findsOneWidget);
    expect(find.byKey(const Key('calendar-edit-location')), findsNothing);
    await _appointment(t);
    expect(find.byKey(const Key('calendar-edit-location')), findsOneWidget);
    expect(find.byKey(const Key('calendar-edit-contact-name')), findsOneWidget);
    expect(
      find.byKey(const Key('calendar-edit-contact-phone')),
      findsOneWidget,
    );
  });

  testWidgets('typed location and contact are saved', (t) async {
    final repo = await _pumpEditor(t);
    await _appointment(t);
    await t.enterText(
      find.byKey(const Key('calendar-edit-location')),
      'Clinic',
    );
    await t.enterText(
      find.byKey(const Key('calendar-edit-contact-name')),
      'Front desk',
    );
    await t.enterText(
      find.byKey(const Key('calendar-edit-contact-phone')),
      '555',
    );
    await _titleAndSave(t, 'Dentist');
    final saved = repo.events.values.single;
    expect(saved.kind, EventKind.appointment);
    expect(saved.location, const AppointmentLocation(text: 'Clinic'));
    expect(
      saved.contact,
      const AppointmentContact(name: 'Front desk', phone: '555'),
    );
  });

  testWidgets('choosing a contact fills name, phone and links it', (t) async {
    final repo = await _pumpEditor(
      t,
      contacts: [_contact('c1', 'Dr Lee', phone: '555', address: '1 Main St')],
    );
    await _appointment(t);
    await _choose(t, 'Dr Lee');
    await t.tap(find.byKey(const Key('calendar-edit-use-contact-address')));
    await t.pumpAndSettle();
    await _titleAndSave(t, 'Dentist');
    final saved = repo.events.values.single;
    expect(
      saved.contact,
      const AppointmentContact(contactId: 'c1', name: 'Dr Lee', phone: '555'),
    );
    expect(saved.location, const AppointmentLocation(text: '1 Main St'));
  });

  testWidgets('typing in the name unlinks the contact', (t) async {
    final repo = await _pumpEditor(
      t,
      contacts: [_contact('c1', 'Dr Lee', phone: '555')],
    );
    await _appointment(t);
    await _choose(t, 'Dr Lee');
    await t.enterText(
      find.byKey(const Key('calendar-edit-contact-name')),
      'Dr Lee (office)',
    );
    await _titleAndSave(t, 'Dentist');
    final c = repo.events.values.single.contact!;
    expect(c.contactId, isNull);
    expect(c.name, 'Dr Lee (office)');
  });

  testWidgets('remove contact clears name, phone and link', (t) async {
    final repo = await _pumpEditor(
      t,
      contacts: [_contact('c1', 'Dr Lee', phone: '555')],
    );
    await _appointment(t);
    await _choose(t, 'Dr Lee');
    await t.tap(find.byKey(const Key('calendar-edit-clear-contact')));
    await t.pumpAndSettle();
    await _titleAndSave(t, 'Dentist');
    expect(repo.events.values.single.contact, isNull);
  });

  testWidgets('no contacts: no Choose button', (t) async {
    await _pumpEditor(t);
    await _appointment(t);
    expect(find.byKey(const Key('calendar-edit-choose-contact')), findsNothing);
  });

  testWidgets('linked event has no type control', (t) async {
    await _pumpEditor(t, event: _linkedBirthday());
    expect(find.byKey(const Key('calendar-edit-kind')), findsNothing);
  });
}
