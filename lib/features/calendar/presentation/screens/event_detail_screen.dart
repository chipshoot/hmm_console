import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/help/undoable_action.dart';
import '../../../../core/navigation/route_names.dart';
import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../activity/presentation/activity_summary.dart';
import '../../../activity/states/activity_kinds_provider.dart';
import '../../../activity/states/planned_sessions.dart';
import '../../../contacts/domain/contact_duplicates.dart';
import '../../../contacts/states/contact_duplicates_state.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../contract/calendar_errors.dart';
import '../../contract/dated_note.dart';
import '../../contract/i_calendar_repository.dart';
import '../../domain/calendar_event.dart';
import '../../domain/event_time.dart';
import '../../domain/linked_event.dart';
import '../../linked/dated_note_sources_provider.dart';
import '../../linked/linked_source_location.dart';
import '../appointment_links.dart';
import '../linked_event_title.dart';
import '../../states/calendar_providers.dart';
import '../../states/calendar_view_state.dart' show deviceResolver;
import '../../states/event_edit_state.dart';
import '../widgets/calendar_cloud_api_message.dart';
import '../widgets/reminder_list_editor.dart' show reminderLabel;
import '../widgets/repeat_picker.dart' show describeRuleText;
import '../widgets/unreadable_event_tile.dart';

enum _Delete { one, following, series }

/// "Diabetes" for `diabetes`; an unknown subsystem shows its own name.
String subsystemLabel(String subsystem, AppLocalizations l) =>
    switch (subsystem) {
      'diabetes' => l.calendarSubsystemDiabetes,
      kLinkedSubsystemLicence => l.calendarSubsystemDriverLicence,
      kLinkedSubsystemAutomobile => l.calendarSubsystemAutomobile,
      kLinkedSubsystemInsurance => l.calendarSubsystemInsurance,
      kLinkedSubsystemScheduledService => l.calendarSubsystemScheduledService,
      kLinkedSubsystemContacts => l.calendarSubsystemContacts,
      _ =>
        subsystem.isEmpty
            ? subsystem
            : subsystem[0].toUpperCase() + subsystem.substring(1),
    };

Object _unwrap(Object e) {
  var x = e;
  while (x is ProviderException) {
    x = x.exception;
  }
  return x;
}

/// One event: title, when, repeat in words, reminders, notes, the owning
/// subsystem, and for a repeating event opened at an occurrence ([at]) that
/// occurrence with Done / Skip. A draft offers Approve.
class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId, this.at});

  final String eventId;
  final String? at;

  /// Runs [change] with Undo = saving [snapshot] (R-6). [repo] and [l] are
  /// read by the caller before any await; the snackbar outlives the screen.
  Future<void> _undoable(
    BuildContext context,
    ICalendarRepository repo,
    AppLocalizations l,
    CalendarEvent snapshot, {
    required Object busyKey,
    required Future<void> Function() change,
    required String done,
    required String failed,
    required String undone,
  }) {
    return showUndoableAction(
      context,
      busyKey: busyKey,
      run: change,
      undo: () async {
        await repo.saveEvent(snapshot);
      },
      done: done,
      failed: failed,
      undone: undone,
      undoFailed: l.calendarUndoFailed,
    );
  }

  Future<void> _mark(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
    OccurrenceRef o,
    OccurrenceStatus s,
  ) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(calendarRepositoryProvider);
    final isDone = s == OccurrenceStatus.done;
    return _undoable(
      context,
      repo,
      l,
      e,
      busyKey: ('calendar', e.id, o.originalStart.wireKey),
      change: () async {
        await repo.setOccurrence(e.id, o.withStatus(s));
      },
      done: isDone ? l.calendarOccurrenceDone : l.calendarOccurrenceSkipped,
      failed: isDone
          ? l.calendarOccurrenceDoneFailed
          : l.calendarOccurrenceSkippedFailed,
      undone: isDone
          ? l.calendarOccurrenceDoneUndone
          : l.calendarOccurrenceSkippedUndone,
    );
  }

  Future<_Delete?> _pickDelete(BuildContext context, bool occurrence) {
    final l = AppLocalizations.of(context);
    final options = occurrence
        ? {
            _Delete.one: l.calendarDeleteThis,
            _Delete.following: l.calendarDeleteFollowing,
            _Delete.series: l.calendarDeleteSeries,
          }
        : {_Delete.series: l.calendarDelete};
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return showCupertinoModalPopup<_Delete>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          actions: [
            for (final e in options.entries)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(ctx, e.key),
                child: Text(e.value),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
        ),
      );
    }
    return showModalBottomSheet<_Delete>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in options.entries)
              ListTile(
                leading: Icon(
                  e.key == _Delete.one
                      ? Icons.event_busy_outlined
                      : Icons.delete_outline,
                ),
                title: Text(e.value),
                onTap: () => Navigator.pop(ctx, e.key),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
    OccurrenceRef? o,
  ) async {
    // Everything needed after the picker is read before awaiting it.
    final l = AppLocalizations.of(context);
    final repo = ref.read(calendarRepositoryProvider);
    final navigator = Navigator.of(context);
    final choice = await _pickDelete(context, o != null);
    // showUndoableAction needs a live context for its snackbar.
    if (choice == null || !context.mounted) return;

    Future<void> deleteSeries() async {
      var removed = false;
      await _undoable(
        context,
        repo,
        l,
        e,
        busyKey: ('calendar-delete', e.id),
        change: () async {
          await repo.deleteEvent(e.id);
          removed = true;
        },
        done: l.calendarSeriesDeleted,
        failed: l.calendarSeriesDeleteFailed,
        undone: l.calendarSeriesDeleteUndone,
      );
      if (removed && navigator.mounted && navigator.canPop()) navigator.pop();
    }

    switch (choice) {
      case _Delete.series:
        await deleteSeries();
      case _Delete.one:
        await _undoable(
          context,
          repo,
          l,
          e,
          busyKey: ('calendar', e.id, o!.originalStart.wireKey),
          change: () async {
            await repo.setOccurrence(
              e.id,
              o.withStatus(OccurrenceStatus.cancelled),
            );
          },
          done: l.calendarOccurrenceDeleted,
          failed: l.calendarOccurrenceDeleteFailed,
          undone: l.calendarOccurrenceDeleteUndone,
        );
      case _Delete.following:
        final truncated = truncateBefore(e, o!.originalStart);
        if (truncated == null) {
          // The first occurrence: "this and following" is the whole series.
          await deleteSeries();
          return;
        }
        await _undoable(
          context,
          repo,
          l,
          e,
          busyKey: ('calendar-following', e.id),
          change: () async {
            await repo.saveEvent(truncated);
          },
          done: l.calendarFollowingDeleted,
          failed: l.calendarFollowingDeleteFailed,
          undone: l.calendarFollowingDeleteUndone,
        );
    }
  }

  /// Goes to the screen the linked event's date comes from, or says it is
  /// gone. The sources are read before the lookup awaits.
  Future<void> _openSource(
    BuildContext context,
    WidgetRef ref,
    EventOwner owner,
  ) async {
    final l = AppLocalizations.of(context);
    final sources = ref.read(datedNoteSourcesProvider);
    final messenger = ScaffoldMessenger.of(context);
    String? location;
    try {
      location = await linkedSourceLocation(sources, owner);
    } catch (err) {
      debugPrint('Calendar source lookup failed (${err.runtimeType})');
    }
    if (!context.mounted) return;
    if (location == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.calendarOpenSourceGone)));
      return;
    }
    context.push(location);
  }

  Future<void> _approve(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
  ) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(calendarRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.saveEvent(e.copyWith(draft: false));
    } catch (err) {
      debugPrint('Calendar approve failed (${err.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.calendarApproveFailed)));
    }
  }

  String _when(CalendarEvent e, OccurrenceRef? o, AppLocalizations l) {
    final seriesStart = wallOf(e.start);
    final start = o != null ? wallOf(o.effectiveStart) : seriesStart;
    final stored = e.end;
    DateTime? end;
    if (stored != null) {
      final length = wallDiff(wallOf(stored), seriesStart);
      if (!length.isNegative) end = wallAdd(start, length);
    }
    final date = DateFormat.yMMMEd(l.localeName);
    final time = DateFormat.jm(l.localeName);
    if (e.start is AllDay || o?.effectiveStart is AllDay) {
      final last = end != null && dateOnly(end).isAfter(dateOnly(start))
          ? ' – ${date.format(end)}'
          : '';
      return '${date.format(start)}$last · ${l.calendarAllDay}';
    }
    if (end == null) return '${date.format(start)} · ${time.format(start)}';
    if (dateOnly(end) == dateOnly(start)) {
      return '${date.format(start)} · '
          '${time.format(start)} – ${time.format(end)}';
    }
    return '${date.format(start)} ${time.format(start)} – '
        '${date.format(end)} ${time.format(end)}';
  }

  /// [t] as a UTC instant, wall times read in the device zone.
  static DateTime _instant(EventTime t) {
    final resolve = deviceResolver();
    return switch (t) {
      FixedTime(:final instant) => instant.toUtc(),
      FloatingTime(
        :final year,
        :final month,
        :final day,
        :final hour,
        :final minute,
      ) =>
        resolve(year, month, day, hour, minute),
      AllDay(:final year, :final month, :final day) => resolve(
        year,
        month,
        day,
        0,
        0,
      ),
    };
  }

  /// The shown occurrence's key and start: the opened occurrence, or the
  /// event's own start for a one-off. Null for a series opened without one.
  static OccurrenceKey? _occurrenceKey(CalendarEvent e, OccurrenceRef? o) {
    if (o != null) {
      return (
        eventId: e.id,
        wireKey: o.originalStart.wireKey,
        around: o.occurrence?.start ?? _instant(o.effectiveStart),
      );
    }
    if (isRepeating(e)) return null;
    return (eventId: e.id, wireKey: e.start.wireKey, around: _instant(e.start));
  }

  /// One "Logged: Walk · 30 min" row per activity logged against the shown
  /// occurrence; none when Activity is unavailable.
  /// Location and contact rows of an appointment; none for other kinds.
  List<Widget> _appointmentRows(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
  ) {
    if (e.kind != EventKind.appointment) return const [];
    final l = AppLocalizations.of(context);
    final location = e.location?.text.trim() ?? '';
    final stored = e.contact;
    final contacts = ref.watch(contactsStateProvider).value;
    final aliases =
        ref.watch(contactMergeAliasesProvider).value ??
        const <String, String>{};
    final contact = stored == null
        ? null
        : resolveAppointmentContact(stored, contacts, aliases: aliases);
    final linkedId = stored?.contactId == null
        ? null
        : followMerges(stored!.contactId!, aliases);
    final linkedExists =
        linkedId != null && (contacts?.any((c) => c.id == linkedId) ?? false);
    final tel = telUri(contact?.phone);
    final sms = smsUri(contact?.phone);

    Future<void> open(Uri u) async {
      final messenger = ScaffoldMessenger.of(context);
      final launch = ref.read(appointmentLauncherProvider);
      bool ok;
      try {
        ok = await launch(u);
      } catch (_) {
        ok = false;
      }
      if (!ok) {
        messenger.showSnackBar(SnackBar(content: Text(l.calendarLaunchFailed)));
      }
    }

    final contactLabel = contact == null
        ? ''
        : (contact.name.trim().isNotEmpty
              ? contact.name.trim()
              : (contact.phone ?? '').trim());
    final detail = e.location?.detail?.trim() ?? '';
    final early = e.location?.arriveEarlyMinutes ?? 0;
    final meeting = e.meeting;
    final join = meeting?.joinUri;
    return [
      if (location.isNotEmpty)
        ListTile(
          key: const Key('calendar-location'),
          leading: const Icon(Icons.place_outlined),
          title: Text(location),
          onTap: () => open(mapsUri(location, Theme.of(context).platform)),
        ),
      if (detail.isNotEmpty)
        ListTile(
          key: const Key('calendar-where-inside'),
          leading: const Icon(Icons.meeting_room_outlined),
          title: Text(detail),
          subtitle: Text(l.calendarWhereInside),
        ),
      if (early > 0)
        ListTile(
          key: const Key('calendar-arrive-early'),
          leading: const Icon(Icons.schedule),
          title: Text(l.calendarArriveEarlyShown(early)),
        ),
      if (meeting != null)
        ListTile(
          key: const Key('calendar-meeting'),
          leading: const Icon(Icons.videocam_outlined),
          title: Text(meeting.link),
          subtitle: (meeting.note ?? '').trim().isEmpty
              ? null
              : Text(meeting.note!),
          trailing: join == null
              ? null
              : FilledButton(
                  key: const Key('event-join'),
                  onPressed: () => open(join),
                  child: Text(l.calendarJoin),
                ),
        ),
      if (contact != null && contactLabel.isNotEmpty)
        ListTile(
          key: const Key('calendar-contact'),
          leading: const Icon(Icons.person_outline),
          title: Text(contactLabel),
          subtitle: contact.name.trim().isNotEmpty && contact.phone != null
              ? Text(contact.phone!)
              : null,
          onTap: linkedExists
              ? () => context.pushNamed(
                  RouterNames.contactDetail.name,
                  pathParameters: {'id': linkedId},
                )
              : null,
          trailing: tel == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HmmIconButton(
                      key: const Key('calendar-contact-call'),
                      icon: Icons.call,
                      tooltip: l.calendarCall,
                      onPressed: () => open(tel),
                    ),
                    HmmIconButton(
                      key: const Key('calendar-contact-message'),
                      icon: Icons.message_outlined,
                      tooltip: l.calendarMessage,
                      onPressed: () => open(sms!),
                    ),
                  ],
                ),
        ),
    ];
  }

  List<Widget> _logged(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
    OccurrenceRef? o,
  ) {
    final key = _occurrenceKey(e, o);
    if (key == null) return const [];
    final activities =
        ref.watch(activitiesForOccurrenceProvider(key)).value ?? const [];
    if (activities.isEmpty) return const [];
    final l = AppLocalizations.of(context);
    final kinds = ref.watch(activityKindRegistryProvider);
    return [
      for (final a in activities)
        ListTile(
          key: ValueKey('calendar-logged-${a.id}'),
          leading: const Icon(Icons.directions_run),
          title: Text(l.activityLoggedLine(activitySummary(a, kinds, l))),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.pushNamed(
            RouterNames.activityEdit.name,
            pathParameters: {'id': a.id},
          ),
        ),
    ];
  }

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

  Widget _doneSkip(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
    OccurrenceRef o,
  ) {
    final l = AppLocalizations.of(context);
    void done() => _mark(context, ref, e, o, OccurrenceStatus.done);
    void skip() => _mark(context, ref, e, o, OccurrenceStatus.skipped);
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Row(
        children: [
          Expanded(
            child: CupertinoButton.filled(
              onPressed: done,
              child: Text(l.calendarMarkDone),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CupertinoButton(
              onPressed: skip,
              child: Text(l.calendarSkip),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: done,
            icon: const Icon(Icons.check),
            label: Text(l.calendarMarkDone),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: skip,
            icon: const Icon(Icons.redo),
            label: Text(l.calendarSkip),
          ),
        ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent e,
    OccurrenceRef? o,
  ) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The age needs an occurrence: opened without ?at= (from Notes) the
    // start is the birth date itself.
    final title =
        eventTitleWithOverride(e, o?.titleOverride, l) +
        (o == null
            ? ''
            : birthdayAgeSuffix(e, eventTimeDate(o.originalStart), l));
    final status = o?.status;
    final statusText = switch (status) {
      OccurrenceStatus.done => l.calendarStatusDone,
      OccurrenceStatus.skipped => l.calendarStatusSkipped,
      OccurrenceStatus.cancelled => l.calendarStatusCancelled,
      _ => null,
    };
    final owner = e.owner;
    final notes = e.notes;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (e.draft)
          Card(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.calendarDraftBanner)),
                  TextButton.icon(
                    onPressed: () => _approve(context, ref, e),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(l.calendarApprove),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title, style: theme.textTheme.headlineSmall),
        ),
        ListTile(
          leading: const Icon(Icons.schedule),
          title: Text(_when(e, o, l)),
          subtitle: statusText == null ? null : Text(statusText),
        ),
        ListTile(
          leading: const Icon(Icons.repeat),
          title: Text(
            isRepeating(e)
                ? describeRuleText(e.rrule!, l)
                : l.calendarDoesNotRepeat,
          ),
        ),
        ..._appointmentRows(context, ref, e),
        if (owner != null)
          ListTile(
            leading: const Icon(Icons.extension_outlined),
            title: Text(
              l.calendarFromSubsystem(subsystemLabel(owner.subsystem, l)),
            ),
          ),
        if (owner != null && linkedInfoOf(e) != null)
          ListTile(
            key: const Key('calendar-open-source'),
            leading: const Icon(Icons.link),
            title: Text(
              l.calendarOpenSource(subsystemLabel(owner.subsystem, l)),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openSource(context, ref, owner),
          ),
        if (e.reminders.isEmpty)
          ListTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: Text(l.calendarNoReminders),
          ),
        for (final r in e.reminders)
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(reminderLabel(r.minutesBefore, l)),
          ),
        if (e.timeSensitive)
          ListTile(
            leading: const Icon(Icons.notification_important_outlined),
            title: Text(l.calendarTimeSensitive),
          ),
        if (notes != null && notes.trim().isNotEmpty)
          ListTile(leading: const Icon(Icons.notes), title: Text(notes)),
        ..._logged(context, ref, e, o),
        if (o != null && status != OccurrenceStatus.cancelled)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _doneSkip(context, ref, e, o),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(calendarEventProvider(eventId));
    final event = async.hasError ? null : async.value;
    final occurrence = event == null ? null : resolveOccurrence(event, at);

    Widget body;
    if (async.hasError) {
      final e = _unwrap(async.error!);
      if (isCalendarCloudApiUnavailable(e)) {
        body = const CalendarCloudApiMessage();
      } else if (e is CalendarEventUnreadable) {
        body = ListView(children: [UnreadableEventTile(eventId: eventId)]);
      } else {
        debugPrint('Calendar event failed to load (${e.runtimeType})');
        body = _message(l.calendarEventLoadFailed);
      }
    } else if (async.hasValue) {
      body = event == null
          ? _message(l.calendarEventNotFound, l.calendarEventNotFoundHint)
          : _content(context, ref, event, occurrence);
    } else {
      body = const Center(child: CircularProgressIndicator.adaptive());
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.calendarEventTitle),
        actions: [
          if (event != null) ...[
            HmmIconButton(
              icon: adaptiveIcon(
                context,
                material: Icons.edit_outlined,
                apple: CupertinoIcons.pencil,
              ),
              tooltip: l.calendarEdit,
              onPressed: () => context.pushNamed(
                RouterNames.calendarEventEdit.name,
                pathParameters: {'id': event.id},
                queryParameters: {'at': ?at},
              ),
            ),
            // A linked event is removed at its source, never here.
            if (linkedInfoOf(event) == null)
              HmmIconButton(
                icon: adaptiveIcon(
                  context,
                  material: Icons.more_vert,
                  apple: CupertinoIcons.ellipsis_circle,
                ),
                tooltip: l.calendarMoreActions,
                onPressed: () => _delete(context, ref, event, occurrence),
              ),
          ],
          const HelpButton(helpId: HelpId.calendarEvent),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}
