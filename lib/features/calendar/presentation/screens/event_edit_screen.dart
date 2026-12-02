import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../contract/calendar_errors.dart';
import '../../contract/i_calendar_repository.dart';
import '../../../../core/data/local/local_hmm_note_repository.dart';
import '../../../../core/data/repository_providers.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../../health/domain/health_case.dart';
import '../../../health/states/health_appointments_state.dart';
import '../../../health/states/health_cases_state.dart';
import '../../domain/calendar_event.dart';
import '../../domain/linked_event.dart';
import '../../notifications/local_reminder_scheduler.dart';
import '../../notifications/reminder_sync.dart';
import '../../states/calendar_providers.dart';
import '../../states/event_edit_state.dart';
import '../../states/remind_on_device_provider.dart';
import '../linked_event_title.dart';
import '../appointment_sheet_scan.dart';
import '../dev/sheet_readout.dart';
import '../widgets/appointment_editor.dart';
import '../widgets/calendar_cloud_api_message.dart';
import '../widgets/edit_scope_dialog.dart';
import '../widgets/platform_date_time_pickers.dart';
import '../widgets/reminder_list_editor.dart';
import '../widgets/repeat_picker.dart';
import '../widgets/unreadable_event_tile.dart';
import 'event_detail_screen.dart' show subsystemLabel;

enum _Load { loading, ready, notFound, unreadable, cloudApi, failed }

/// Creates an event ([eventId] null, prefilled on [day]) or edits one. For a
/// repeating event opened at an occurrence ([at] = its `originalStart`
/// wireKey) the form shows that occurrence, and saving asks whether the
/// change is for this occurrence or all of them.
class EventEditScreen extends ConsumerStatefulWidget {
  const EventEditScreen({
    super.key,
    this.eventId,
    this.at,
    this.day,
    this.presetKind,
    this.presetContactId,
    this.presetCaseId,
  });

  final String? eventId;
  final String? at;
  final DateTime? day;

  /// For a new event: start as this kind (e.g. an appointment from Health).
  final EventKind? presetKind;

  /// For a new appointment: fill the contact (name, first phone) and the
  /// place (first address) from this Hmm contact.
  final String? presetContactId;

  /// For a new appointment: link it to this health case.
  final int? presetCaseId;

  @override
  ConsumerState<EventEditScreen> createState() => _EventEditScreenState();
}

class _EventEditScreenState extends ConsumerState<EventEditScreen> {
  var _load = _Load.loading;
  CalendarEvent? _event;
  OccurrenceRef? _at;
  EventForm? _initial;
  late EventForm _form;
  var _saving = false;
  var _showErrors = false;
  final _title = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Starts loading the stored "Remind on this device" choice early.
    ref.read(remindOnDeviceProvider);
    final ICalendarRepository repo;
    try {
      repo = ref.read(calendarRepositoryProvider);
    } catch (e) {
      _load = isCalendarCloudApiUnavailable(e) ? _Load.cloudApi : _Load.failed;
      return;
    }
    final id = widget.eventId;
    if (id == null) {
      final blank = EventForm.newOn(
        widget.day ?? DateTime.now(),
        DateTime.now(),
      );
      _setForm(
        widget.presetKind == null
            ? blank
            : blank.copyWith(kind: widget.presetKind),
      );
      _caseId = widget.presetCaseId;
      _caseTouched = widget.presetCaseId != null;
      if (widget.presetContactId != null) {
        _fillContact(widget.presetContactId!);
      }
      _load = _Load.ready;
    } else {
      _read(repo, id);
    }
  }

  /// The health case this event's note is attached to, as loaded, and as
  /// edited. Only a preset or a pick in the Case row writes the link.
  int? _loadedCaseId;
  int? _caseId;
  bool _caseTouched = false;

  Future<void> _fillContact(String contactId) async {
    try {
      final all = await ref.read(contactsStateProvider.future);
      final c = all.where((c) => c.id == contactId).firstOrNull;
      if (c == null || !mounted) return;
      final f = _form;
      _update(
        f.copyWith(
          contactId: c.id,
          contactName: c.displayName,
          contactPhone: c.phones.firstOrNull?.number ?? '',
          locationText: f.locationText.trim().isEmpty
              ? (c.addresses.firstOrNull?.value ?? '')
              : f.locationText,
        ),
      );
    } catch (e) {
      debugPrint('Appointment contact not filled (${e.runtimeType})');
    }
  }

  Future<void> _readCase(String eventId) async {
    try {
      final note = await ref
          .read(hmmNoteRepositoryProvider)
          .getNoteByUuid(eventId);
      final parent = note?.parentNoteId;
      if (parent == null) return;
      final cases = await ref.read(healthCasesStateProvider.future);
      if (!cases.any((c) => c.id == parent) || !mounted) return;
      setState(() => _loadedCaseId = _caseId = parent);
    } catch (e) {
      // No case store (e.g. Cloud API mode): the event simply has no case.
      debugPrint('Event case not read (${e.runtimeType})');
    }
  }

  Future<void> _pickCase(List<HealthCase> cases) async {
    final l = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              key: const Key('event-case-option-none'),
              title: Text(l.eventCaseNone),
              onTap: () => Navigator.of(ctx).pop(-1),
            ),
            for (final c in cases)
              ListTile(
                key: Key('event-case-option-${c.id}'),
                leading: const Icon(Icons.folder_outlined),
                title: Text(c.title),
                selected: c.id == _caseId,
                onTap: () => Navigator.of(ctx).pop(c.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _caseId = picked < 0 ? null : picked;
      _caseTouched = true;
    });
  }

  Widget _caseRow(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cases = switch (ref.watch(healthCasesStateProvider)) {
      AsyncData(:final value) => value,
      _ => const <HealthCase>[],
    };
    final title = cases.where((c) => c.id == _caseId).firstOrNull?.title;
    return ListTile(
      key: const Key('event-case-row'),
      leading: const Icon(Icons.folder_outlined),
      title: Text(l.eventCaseLabel),
      subtitle: Text(title ?? l.eventCaseNone),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _pickCase(cases),
    );
  }

  bool _scanningSheet = false;

  /// The last scanned page, kept while this screen is open so Read with AI
  /// can read it: the page, the form before the scan and right after it.
  ({SheetScan scan, EventForm before, EventForm after})? _lastSheet;

  /// Scan sheet: read an appointment letter on the phone and fill what is
  /// still empty.
  Future<void> _scanSheet() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final scan = ref.read(appointmentSheetScanProvider);
    setState(() => _scanningSheet = true);
    try {
      final result = await scan(context, ref);
      if (!mounted || result == null) return;
      final draft = result.draft;
      if (ref.read(sheetReadoutProvider) && draft?.rawText != null) {
        await showSheetReadout(context, draft!.rawText, address: draft.address);
        if (!mounted) return;
      }
      final before = _form;
      var filled = 0;
      if (draft != null && !draft.isEmpty) {
        final (next, n) = applyAppointmentSheet(
          _form,
          draft,
          isNew: _event == null,
        );
        _setForm(next);
        filled = n;
        setState(() {});
      }
      setState(() => _lastSheet = (scan: result, before: before, after: _form));
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            draft == null || draft.isEmpty
                ? l.calendarScanNothing
                : filled == 0
                ? l.calendarScanMatches
                : l.calendarScanFilled(filled),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Appointment sheet scan failed (${e.runtimeType})');
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l.calendarScanNothing)));
      }
    } finally {
      if (mounted) setState(() => _scanningSheet = false);
    }
  }

  /// Hidden: a long press on Scan sheet turns the test readout on or off.
  void _toggleSheetReadout() {
    final on = ref.read(sheetReadoutProvider.notifier).toggle();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(on ? 'Scan readout on' : 'Scan readout off')),
      );
  }

  /// Reads the same page with the user's AI provider. What the AI reads
  /// replaces what the phone filled from that scan; anything typed since the
  /// scan is kept (then the AI only fills empty fields).
  Future<void> _readSheetWithAi() async {
    final last = _lastSheet;
    if (!mounted || last == null) return;
    final (:scan, :before, :after) = last;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ai = ref.read(appointmentSheetAiProvider);
    setState(() => _scanningSheet = true);
    try {
      final r = await ai(context, ref, scan);
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      if (r.message != null) {
        messenger.showSnackBar(SnackBar(content: Text(r.message!)));
      }
      final d = r.draft;
      if (d == null) return;
      final untouched = identical(_form, after);
      final (next, n) = untouched
          ? applyAiSheet(before, d, scan.draft, isNew: _event == null)
          : applyAppointmentSheet(_form, d, isNew: _event == null);
      _setForm(next);
      // Read: let the page go.
      setState(() => _lastSheet = null);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            n == 0 ? l.calendarScanMatches : l.calendarScanFilled(n),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _scanningSheet = false);
    }
  }

  void _setForm(EventForm f) {
    _form = f;
    _title.text = f.title;
    _notes.text = f.notes;
  }

  Future<void> _read(ICalendarRepository repo, String id) async {
    _Load next;
    try {
      final e = await repo.getEvent(id);
      if (e == null) {
        next = _Load.notFound;
      } else {
        _event = e;
        _at = resolveOccurrence(e, widget.at);
        _initial = EventForm.fromEvent(e, at: _at);
        _setForm(_initial!);
        _readCase(e.id);
        next = _Load.ready;
      }
    } on CalendarEventUnreadable {
      next = _Load.unreadable;
    } catch (e) {
      // Type only: the error text can quote stored event data.
      debugPrint('Calendar event failed to load (${e.runtimeType})');
      next = _Load.failed;
    }
    if (mounted) setState(() => _load = next);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _update(EventForm f) => setState(() => _form = f);

  /// True when a field only the series has (repeat, reminders, Time Sensitive,
  /// notes, the
  /// length: an override has no end of its own) was changed: such an edit can
  /// only apply to all occurrences.
  bool _seriesFieldsChanged(EventForm f, EventForm initial) {
    if (f.repeatChangedFrom(initial) ||
        f.notes.trim() != initial.notes.trim()) {
      return true;
    }
    if (wallDiff(f.end, f.start) != wallDiff(initial.end, initial.start)) {
      return true;
    }
    if (f.timeSensitive != initial.timeSensitive) return true;
    if (f.appointmentChangedFrom(initial)) return true;
    if (f.reminders.length != initial.reminders.length) return true;
    for (var i = 0; i < f.reminders.length; i++) {
      if (f.reminders[i] != initial.reminders[i]) return true;
    }
    return false;
  }

  Future<void> _save() async {
    final f = _form;
    if (!f.canSave) {
      setState(() => _showErrors = true);
      return;
    }
    final l = AppLocalizations.of(context);
    // Everything needed after an await is read now.
    final repo = ref.read(calendarRepositoryProvider);
    final remind = ref.read(remindOnDeviceProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    final denied = ref.read(calendarPermissionDeniedProvider.notifier);
    final sync = ref.read(reminderSyncProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final base = _event;
    final at = _at;
    final initial = _initial;
    // The note store links a case; where it can't open, no link changes.
    IHmmNoteRepository? notes;
    try {
      notes = ref.read(hmmNoteRepositoryProvider);
    } catch (_) {
      notes = null;
    }
    final container = ProviderScope.containerOf(context, listen: false);
    final caseId = _caseId;
    final caseTouched = _caseTouched;
    final loadedCaseId = _loadedCaseId;

    var scope = EditScope.all;
    if (base != null &&
        at != null &&
        initial != null &&
        isRepeating(base) &&
        linkedInfoOf(base) == null &&
        !_seriesFieldsChanged(f, initial) &&
        // A case link belongs to the whole series (the event's note), so a
        // case change saves for all occurrences, like notes and reminders.
        !(caseTouched && caseId != loadedCaseId)) {
      final s = await showEditScopeDialog(context);
      if (s == null || !mounted) return;
      scope = s;
    }

    setState(() => _saving = true);
    final bool hasDeviceReminder;
    String? savedId = base?.id;
    try {
      if (scope == EditScope.thisOccurrence) {
        final o = buildOccurrenceOverride(base!, at!, initial!, f);
        if (o != null) await repo.setOccurrence(base.id, o);
        hasDeviceReminder = base.reminders.any(
          (r) => r.channel == ReminderChannel.device,
        );
      } else {
        final saved = await repo.saveEvent(
          buildEvent(f, base: base, initial: initial, now: DateTime.now()),
        );
        savedId = saved.id;
        hasDeviceReminder = f.hasDeviceReminder;
      }
    } catch (e) {
      debugPrint('Calendar event failed to save (${e.runtimeType})');
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l.calendarSaveFailed)));
      return;
    }
    // The case link lives on the event's note (its parent), so it is set
    // after the event exists. Appointments only; General drops it.
    if (savedId != null && notes != null) {
      final target = f.kind == EventKind.appointment
          ? (caseTouched ? caseId : loadedCaseId)
          : null;
      if (target != loadedCaseId || (caseTouched && target != null)) {
        try {
          await setEventCase(notes, savedId, target);
          container.invalidate(healthAppointmentsProvider);
        } catch (e) {
          debugPrint('Event case link not saved (${e.runtimeType})');
        }
      }
    }
    // ReminderSync picks the change up through repo.changes().
    try {
      await askReminderPermissionIfFirst(
        remindOnDevice: remind,
        hasDeviceReminder: hasDeviceReminder,
        scheduler: scheduler,
        denied: denied,
        afterAsk: sync.trigger,
      );
    } catch (e) {
      debugPrint('Notification permission request failed (${e.runtimeType})');
    }
    if (navigator.mounted && navigator.canPop()) {
      navigator.pop();
    } else if (mounted) {
      setState(() => _saving = false);
    }
  }

  Future<void> _pickStart({required bool time}) async {
    final picked = await (time
        ? showPlatformTimePicker(context, _form.start)
        : showPlatformDatePicker(context, _form.start));
    if (picked == null || !mounted) return;
    // The end moves with the start, keeping the length.
    final length = wallDiff(_form.end, _form.start);
    _update(
      _form.copyWith(
        start: picked,
        end: wallAdd(picked, length.isNegative ? Duration.zero : length),
      ),
    );
  }

  Future<void> _pickEnd({required bool time}) async {
    final picked = await (time
        ? showPlatformTimePicker(context, _form.end)
        : showPlatformDatePicker(context, _form.end));
    if (picked == null || !mounted) return;
    _update(_form.copyWith(end: picked));
  }

  void _setAllDay(bool on) {
    final f = _form;
    if (on == f.allDay) return;
    if (on) {
      _update(
        f.copyWith(
          allDay: true,
          start: dateOnly(f.start),
          end: dateOnly(f.end),
        ),
      );
    } else {
      final start = DateTime(f.start.year, f.start.month, f.start.day, 9);
      final days = dateOnly(f.end).difference(dateOnly(f.start)).inDays;
      _update(
        f.copyWith(
          allDay: false,
          start: start,
          end: wallAdd(start, Duration(days: days < 0 ? 0 : days, hours: 1)),
        ),
      );
    }
  }

  Widget _timeRow(
    BuildContext context, {
    required String label,
    required DateTime value,
    required String keyPrefix,
    required VoidCallback onDate,
    required VoidCallback onTime,
  }) {
    final l = AppLocalizations.of(context);
    return ListTile(
      title: Text(label),
      trailing: Wrap(
        spacing: 4,
        children: [
          TextButton(
            key: Key('$keyPrefix-date'),
            onPressed: onDate,
            child: Text(
              DateFormat.yMMMEd(l.localeName).format(value),
              semanticsLabel:
                  '${l.calendarPickDate}: '
                  '${DateFormat.yMMMEd(l.localeName).format(value)}',
            ),
          ),
          if (!_form.allDay)
            TextButton(
              key: Key('$keyPrefix-time'),
              onPressed: onTime,
              child: Text(
                DateFormat.jm(l.localeName).format(value),
                semanticsLabel:
                    '${l.calendarPickTime}: '
                    '${DateFormat.jm(l.localeName).format(value)}',
              ),
            ),
        ],
      ),
    );
  }

  Widget _formBody(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = _form;
    final error = Theme.of(context).colorScheme.error;
    final base = _event;
    final linked = base == null ? null : linkedInfoOf(base);
    final owner = base?.owner;
    final titleField = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        key: const Key('calendar-edit-title'),
        controller: _title,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: l.calendarTitleLabel,
          border: const OutlineInputBorder(),
          errorText: _showErrors && f.titleMissing
              ? l.calendarTitleRequired
              : null,
        ),
        onChanged: (v) => _update(_form.copyWith(title: v)),
      ),
    );
    final timing = <Widget>[
      SwitchListTile.adaptive(
        key: const Key('calendar-edit-allday'),
        secondary: const Icon(Icons.wb_sunny_outlined),
        title: Text(l.calendarAllDay),
        value: f.allDay,
        onChanged: _setAllDay,
      ),
      _timeRow(
        context,
        label: l.calendarStartLabel,
        value: f.start,
        keyPrefix: 'calendar-edit-start',
        onDate: () => _pickStart(time: false),
        onTime: () => _pickStart(time: true),
      ),
      _timeRow(
        context,
        label: l.calendarEndLabel,
        value: f.end,
        keyPrefix: 'calendar-edit-end',
        onDate: () => _pickEnd(time: false),
        onTime: () => _pickEnd(time: true),
      ),
      if (f.endBeforeStart)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(l.calendarEndBeforeStart, style: TextStyle(color: error)),
        ),
      const Divider(),
      _sectionLabel(context, l.calendarRepeatLabel),
      RepeatPicker(form: f, onChanged: _update),
      const Divider(),
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (linked != null && owner != null) ...[
          ListTile(
            key: const Key('calendar-edit-linked-note'),
            leading: const Icon(Icons.link),
            title: Text(
              l.calendarLinkedChangeIn(subsystemLabel(owner.subsystem, l)),
            ),
          ),
          // The source owns the title, date and repeat; shown, not editable.
          IgnorePointer(
            child: ExcludeFocus(
              child: Opacity(
                opacity: 0.6,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: l.calendarTitleLabel,
                          border: const OutlineInputBorder(),
                        ),
                        child: Text(
                          eventTitleWithOverride(base!, _at?.titleOverride, l),
                        ),
                      ),
                    ),
                    ...timing,
                  ],
                ),
              ),
            ),
          ),
        ] else ...[
          titleField,
          EventKindControl(
            kind: f.kind,
            onChanged: (k) => _update(_form.copyWith(kind: k)),
          ),
          ...timing,
          if (f.kind == EventKind.appointment) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('appointment-scan-sheet'),
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: Text(l.calendarScanSheet),
                    onPressed: _scanningSheet ? null : _scanSheet,
                    onLongPress: _toggleSheetReadout,
                  ),
                  if (_lastSheet != null)
                    OutlinedButton.icon(
                      key: const Key('appointment-scan-ai'),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(l.calendarScanWithAi),
                      onPressed: _scanningSheet ? null : _readSheetWithAi,
                    ),
                ],
              ),
            ),
            AppointmentEditor(form: f, onChanged: _update),
            _caseRow(context),
            const Divider(),
          ],
        ],
        _sectionLabel(context, l.calendarRemindersLabel),
        ReminderListEditor(
          reminders: f.reminders,
          onChanged: (r) => _update(_form.copyWith(reminders: r)),
        ),
        // SwitchListTile.adaptive draws the Cupertino switch on iOS/macOS.
        SwitchListTile.adaptive(
          key: const Key('calendar-edit-time-sensitive'),
          secondary: const Icon(Icons.notification_important_outlined),
          title: Text(l.calendarTimeSensitive),
          subtitle: Text(l.calendarTimeSensitiveSubtitle),
          value: f.timeSensitive,
          onChanged: f.hasDeviceReminder
              ? (v) => _update(_form.copyWith(timeSensitive: v))
              : null,
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const Key('calendar-edit-notes'),
            controller: _notes,
            minLines: 3,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.calendarNotesLabel,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => _update(_form.copyWith(notes: v)),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _message(String title, [String? hint]) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, textAlign: TextAlign.center),
          if (hint != null) ...[
            const SizedBox(height: 8),
            Text(hint, textAlign: TextAlign.center),
          ],
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final body = switch (_load) {
      _Load.loading => const Center(
        child: CircularProgressIndicator.adaptive(),
      ),
      _Load.cloudApi => const CalendarCloudApiMessage(),
      _Load.notFound => _message(
        l.calendarEventNotFound,
        l.calendarEventNotFoundHint,
      ),
      _Load.unreadable => UnreadableEventTile(eventId: widget.eventId ?? ''),
      _Load.failed => _message(l.calendarEventLoadFailed),
      _Load.ready => _formBody(context),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.eventId == null ? l.calendarNewEvent : l.calendarEditEvent,
        ),
        actions: [
          if (_load == _Load.ready)
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(l.calendarSave),
            ),
          const HelpButton(helpId: HelpId.calendarEventEdit),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}
