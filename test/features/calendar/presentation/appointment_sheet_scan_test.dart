import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/features/calendar/contract/i_reminder_scheduler.dart';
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
  AppointmentSheetDraft? draft, {
  SheetAiResult ai = const SheetAiResult(),
  List<SheetScan>? aiCalls,
}) async {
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
      appointmentSheetScanProvider.overrideWithValue(
        (_, _) async => draft == null
            ? null
            : SheetScan(
                draft: draft,
                bytes: Uint8List(4),
                contentType: 'image/jpeg',
              ),
      ),
      appointmentSheetAiProvider.overrideWithValue((_, _, scan) async {
        aiCalls?.add(scan);
        return ai;
      }),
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
  group('Read with AI', () {
    // The phone took the patient's address; the AI reads the clinic's.
    final phone = AppointmentSheetDraft(
      start: DateTime(2030, 3, 14, 9, 30),
      title: 'Fracture Clinic',
      address: '45 Maple Cres, Markham ON L3R 1A1',
      phone: '905-555-0111',
    );
    final ai = AppointmentSheetDraft(
      start: DateTime(2030, 3, 14, 9, 30),
      doctor: 'Dr. Sarah Wong',
      address: '600 University Ave, Toronto ON M5G 1X5',
    );

    testWidgets('replaces what the phone filled, keeps what was typed', (
      t,
    ) async {
      final calls = <SheetScan>[];
      final repo = await _pump(
        t,
        phone,
        ai: SheetAiResult(draft: ai),
        aiCalls: calls,
      );
      await t.enterText(find.byKey(const Key('calendar-edit-title')), 'Knee');
      await t.pump();
      // No page in memory yet: no AI button.
      expect(find.byKey(const Key('appointment-scan-ai')), findsNothing);
      await t.tap(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      // A button beside Scan sheet, not an action in the message bar.
      expect(find.byType(SnackBarAction), findsNothing);
      expect(
        find.ancestor(
          of: find.text('Read with AI'),
          matching: find.byKey(const Key('appointment-scan-ai')),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('appointment-scan-ai')));
      await t.pumpAndSettle();
      expect(calls, hasLength(1));
      // Read: the page is let go, the button goes.
      expect(find.byKey(const Key('appointment-scan-ai')), findsNothing);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final e = repo.events.values.single;
      expect(e.title, 'Knee');
      expect(e.location?.text, '600 University Ave, Toronto ON M5G 1X5');
      expect(e.contact?.name, 'Dr. Sarah Wong');
      // The AI decides the place and phone: the phone's guesses go.
      expect(e.contact?.phone ?? '', isEmpty);
    });

    testWidgets('offered when the phone read nothing', (t) async {
      final repo = await _pump(
        t,
        const AppointmentSheetDraft(),
        ai: SheetAiResult(draft: ai),
      );
      await t.enterText(find.byKey(const Key('calendar-edit-title')), 'Scan');
      await t.pump();
      await t.tap(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      expect(find.text("Couldn't read the sheet"), findsOneWidget);
      await t.tap(find.byKey(const Key('appointment-scan-ai')));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(
        repo.events.values.single.location?.text,
        '600 University Ave, Toronto ON M5G 1X5',
      );
    });

    testWidgets('an AI error is shown and the form is kept', (t) async {
      final repo = await _pump(
        t,
        phone,
        ai: const SheetAiResult(message: 'No AI provider is set up'),
      );
      await t.tap(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('appointment-scan-ai')));
      await t.pumpAndSettle();
      expect(find.text('No AI provider is set up'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(
        repo.events.values.single.location?.text,
        '45 Maple Cres, Markham ON L3R 1A1',
      );
    });
  });
  group('test readout (hidden)', () {
    const read = AppointmentSheetDraft(
      title: 'Fracture Clinic',
      rawText: 'Clinic: Fracture Clinic',
    );

    testWidgets('off by default: no readout after a scan', (t) async {
      await _pump(t, read);
      await t.tap(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      expect(find.text('Scan readout (test)'), findsNothing);
    });

    testWidgets('a long press on Scan sheet turns it on, and off', (t) async {
      await _pump(t, read);
      await t.longPress(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      expect(find.text('Scan readout on'), findsOneWidget);
      await t.tap(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      expect(find.text('Scan readout (test)'), findsOneWidget);
      expect(find.textContaining('Clinic: Aaaaaaaa Clinic'), findsOneWidget);
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
      await t.longPress(find.byKey(const Key('appointment-scan-sheet')));
      await t.pumpAndSettle();
      expect(find.text('Scan readout off'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('calendar.sheetReadout'), isFalse);
    });
  });
}
