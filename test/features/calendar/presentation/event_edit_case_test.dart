import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/calendar/contract/i_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/notifications/local_reminder_scheduler.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_plan.dart';
import 'package:hmm_console/features/calendar/notifications/reminder_sync.dart';
import 'package:hmm_console/features/calendar/presentation/screens/event_edit_screen.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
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

class _Notes implements IHmmNoteRepository {
  final parents = <String, int?>{};
  int _id(String uuid) => uuid.hashCode.abs();
  HmmNote _note(String uuid) => HmmNote(
    id: _id(uuid),
    uuid: uuid,
    subject: 'Event:$uuid',
    authorId: 1,
    parentNoteId: parents[uuid],
    createDate: DateTime(2026),
  );
  @override
  Future<HmmNote?> getNoteByUuid(String uuid) async {
    _known.add(uuid);
    return _note(uuid);
  }

  @override
  Future<HmmNote> setParentNote(int id, int? parentNoteId) async {
    final uuid = parents.keys.firstWhere(
      (u) => _id(u) == id,
      orElse: () => _known.firstWhere((u) => _id(u) == id),
    );
    parents[uuid] = parentNoteId;
    return _note(uuid);
  }

  final _known = <String>[];
  void know(String uuid) => _known.add(uuid);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Cases implements IHealthCaseRepository {
  @override
  Future<List<HealthCase>> listCases() async => [
    HealthCase(id: 7, title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
    HealthCase(id: 8, title: 'Knee physio', date: DateTime(2025, 9, 2)),
  ];
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

CalendarEvent _linkedVisit() => CalendarEvent(
  id: 'v1',
  title: 'Checkup',
  start: FixedTime(DateTime.utc(2030, 1, 20, 15), Duration.zero),
  kind: EventKind.appointment,
  updatedAt: DateTime.utc(2026),
);

Future<(FakeCalendarRepository, _Notes)> _pump(
  WidgetTester t, {
  List<Contact> contacts = const [],
  CalendarEvent? event,
  int? linkedTo,
  EventKind? presetKind,
  String? presetContactId,
  int? presetCaseId,
  String? at,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeCalendarRepository();
  final notes = _Notes();
  if (event != null) {
    repo.seed(event);
    notes.parents[event.id] = linkedTo;
  }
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
      hmmNoteRepositoryProvider.overrideWithValue(notes),
      healthCaseRepositoryModeProvider.overrideWithValue(_Cases()),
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
          at: at,
          day: event == null ? DateTime(2030, 1, 15) : null,
          presetKind: presetKind,
          presetContactId: presetContactId,
          presetCaseId: presetCaseId,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return (repo, notes);
}

Future<void> _save(WidgetTester t, {String? title}) async {
  if (title != null) {
    await t.enterText(find.byKey(const Key('calendar-edit-title')), title);
    await t.pump();
  }
  await t.tap(find.text('Save'));
  await t.pumpAndSettle();
}

CalendarEvent _only(FakeCalendarRepository r) => r.events.values.single;

void main() {
  testWidgets('a contact preset opens an appointment filled from the contact', (
    t,
  ) async {
    final (repo, _) = await _pump(
      t,
      presetKind: EventKind.appointment,
      presetContactId: 'li',
      contacts: [
        _contact('li', 'Amy Li', phone: '416-555-0142', address: '1 Main St'),
      ],
    );
    await _save(t, title: 'Checkup');
    final e = _only(repo);
    expect(e.kind, EventKind.appointment);
    expect(e.contact?.contactId, 'li');
    expect(e.contact?.name, 'Amy Li');
    expect(e.contact?.phone, '416-555-0142');
    expect(e.location?.text, '1 Main St');
  });

  testWidgets('a bare contact fills only the name', (t) async {
    final (repo, _) = await _pump(
      t,
      presetKind: EventKind.appointment,
      presetContactId: 'b',
      contacts: [_contact('b', 'Bare Clinic')],
    );
    await _save(t, title: 'Visit');
    final e = _only(repo);
    expect(e.contact?.name, 'Bare Clinic');
    expect(e.contact?.phone, isNull);
    expect(e.location, isNull);
  });

  testWidgets('a case preset links the new appointment to the case', (t) async {
    final (repo, notes) = await _pump(
      t,
      presetKind: EventKind.appointment,
      presetCaseId: 7,
    );
    expect(find.text('Annual exam 2026'), findsOneWidget);
    await _save(t, title: 'Blood test');
    expect(notes.parents[_only(repo).id], 7);
  });

  testWidgets('editing a linked appointment keeps its case', (t) async {
    final (_, notes) = await _pump(t, event: _linkedVisit(), linkedTo: 7);
    expect(
      find.descendant(
        of: find.byKey(const Key('event-case-row')),
        matching: find.text('Annual exam 2026'),
      ),
      findsOneWidget,
    );
    await _save(t, title: 'Checkup (moved)');
    expect(notes.parents['v1'], 7);
  });

  testWidgets('picking None detaches; picking a case relinks', (t) async {
    final (_, notes) = await _pump(t, event: _linkedVisit(), linkedTo: 7);
    await t.tap(find.byKey(const Key('event-case-row')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('event-case-option-none')));
    await t.pumpAndSettle();
    await _save(t);
    expect(notes.parents['v1'], isNull);
  });

  testWidgets('switching to General clears the case link on save', (t) async {
    final (_, notes) = await _pump(t, event: _linkedVisit(), linkedTo: 7);
    await t.tap(find.text('General'));
    await t.pumpAndSettle();
    await _save(t);
    expect(notes.parents['v1'], isNull);
  });

  testWidgets('a case change on a repeating appointment applies to the '
      'series without asking which occurrences', (t) async {
    final weekly = _linkedVisit().copyWith(rrule: 'FREQ=WEEKLY;COUNT=4');
    final (_, notes) = await _pump(t, event: weekly, at: weekly.start.wireKey);
    await t.tap(find.byKey(const Key('event-case-row')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('event-case-option-8')));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('This event'), findsNothing);
    expect(notes.parents['v1'], 8);
  });
}
