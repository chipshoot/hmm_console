import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../domain/calendar_event.dart';
import '../../states/event_edit_state.dart';
import 'appointment_contact_picker.dart';

bool _isApple(BuildContext context) {
  final p = Theme.of(context).platform;
  return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

/// General / Appointment: a Cupertino segmented control on iOS/macOS, a
/// Material [SegmentedButton] elsewhere.
class EventKindControl extends StatelessWidget {
  const EventKindControl({
    super.key,
    required this.kind,
    required this.onChanged,
  });

  final EventKind kind;
  final ValueChanged<EventKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      EventKind.general: l.calendarKindGeneral,
      EventKind.appointment: l.calendarKindAppointment,
    };
    final Widget control = _isApple(context)
        ? CupertinoSlidingSegmentedControl<EventKind>(
            groupValue: kind,
            children: {
              for (final e in labels.entries)
                e.key: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(e.value),
                ),
            },
            onValueChanged: (v) {
              if (v != null) onChanged(v);
            },
          )
        : SegmentedButton<EventKind>(
            segments: [
              for (final e in labels.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {kind},
            showSelectedIcon: false,
            onSelectionChanged: (s) => onChanged(s.single),
          );
    return Padding(
      key: const Key('calendar-edit-kind'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: SizedBox(width: double.infinity, child: control),
    );
  }
}

/// The appointment rows of the event editor: location and contact.
///
/// Picking a contact copies its name and first phone number and links it;
/// typing over the name or phone unlinks it (it becomes the user's text).
class AppointmentEditor extends ConsumerStatefulWidget {
  const AppointmentEditor({
    super.key,
    required this.form,
    required this.onChanged,
  });

  final EventForm form;
  final ValueChanged<EventForm> onChanged;

  @override
  ConsumerState<AppointmentEditor> createState() => _AppointmentEditorState();
}

class _AppointmentEditorState extends ConsumerState<AppointmentEditor> {
  late final _location = TextEditingController(text: widget.form.locationText);
  late final _name = TextEditingController(text: widget.form.contactName);
  late final _phone = TextEditingController(text: widget.form.contactPhone);
  late final _detail = TextEditingController(text: widget.form.locationDetail);
  late final _link = TextEditingController(text: widget.form.meetingLink);
  late final _meetingNote = TextEditingController(
    text: widget.form.meetingNote,
  );

  @override
  void didUpdateWidget(AppointmentEditor old) {
    super.didUpdateWidget(old);
    // Values set from outside (picking a contact, using its address) show
    // in the fields; typing already matches and leaves the cursor alone.
    void sync(TextEditingController c, String v) {
      if (c.text != v) c.text = v;
    }

    sync(_location, widget.form.locationText);
    sync(_name, widget.form.contactName);
    sync(_phone, widget.form.contactPhone);
    sync(_detail, widget.form.locationDetail);
    sync(_link, widget.form.meetingLink);
    sync(_meetingNote, widget.form.meetingNote);
  }

  @override
  void dispose() {
    _location.dispose();
    _name.dispose();
    _phone.dispose();
    _detail.dispose();
    _link.dispose();
    _meetingNote.dispose();
    super.dispose();
  }

  Future<void> _choose(List<Contact> contacts) async {
    final c = await showAppointmentContactPicker(context, contacts);
    if (c == null || !mounted) return;
    widget.onChanged(
      widget.form.copyWith(
        contactId: c.id,
        contactName: c.displayName,
        contactPhone: c.phones.isEmpty ? '' : c.phones.first.number,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = widget.form;
    final contacts = ref.watch(contactsStateProvider).value ?? const [];
    Contact? linked;
    for (final c in contacts) {
      if (c.id == f.contactId) linked = c;
    }
    final linkedAddress = linked == null || linked.addresses.isEmpty
        ? null
        : linked.addresses.first.value;
    final hasContact =
        f.contactId != null ||
        f.contactName.isNotEmpty ||
        f.contactPhone.isNotEmpty;

    final mode = f.mode;
    InputDecoration deco(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _ModePicker(
            mode: mode,
            onChanged: (m) => widget.onChanged(f.copyWith(mode: m)),
          ),
        ),
        if (mode == AppointmentMode.inPerson) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const Key('calendar-edit-location'),
              controller: _location,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l.calendarLocationLabel,
                prefixIcon: const Icon(Icons.place_outlined),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => widget.onChanged(f.copyWith(locationText: v)),
            ),
          ),
          if (linkedAddress != null && linkedAddress.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                key: const Key('calendar-edit-use-contact-address'),
                icon: const Icon(Icons.home_work_outlined),
                label: Text(l.calendarUseContactAddress),
                onPressed: () =>
                    widget.onChanged(f.copyWith(locationText: linkedAddress)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const Key('appointment-where-inside'),
              controller: _detail,
              textCapitalization: TextCapitalization.sentences,
              decoration: deco(
                l.calendarWhereInside,
                Icons.meeting_room_outlined,
              ),
              onChanged: (v) => widget.onChanged(f.copyWith(locationDetail: v)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButtonFormField<int>(
              key: const Key('appointment-arrive-early'),
              initialValue: f.arriveEarlyMinutes ?? 0,
              decoration: deco(l.calendarArriveEarlyLabel, Icons.schedule),
              items: [
                for (final m in arriveEarlyChoices)
                  DropdownMenuItem(
                    value: m,
                    child: Text(
                      m == 0
                          ? l.calendarArriveEarlyNone
                          : l.calendarArriveEarlyMinutes(m),
                    ),
                  ),
              ],
              onChanged: (v) => widget.onChanged(
                v == null || v == 0
                    ? f.copyWith(clearArriveEarly: true)
                    : f.copyWith(arriveEarlyMinutes: v),
              ),
            ),
          ),
        ],
        if (mode == AppointmentMode.video) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const Key('appointment-meeting-link'),
              controller: _link,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: deco(l.calendarMeetingLink, Icons.link),
              onChanged: (v) => widget.onChanged(f.copyWith(meetingLink: v)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const Key('appointment-meeting-note'),
              controller: _meetingNote,
              decoration: deco(l.calendarMeetingNote, Icons.notes),
              onChanged: (v) => widget.onChanged(f.copyWith(meetingNote: v)),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.calendarContactLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (hasContact)
                HmmIconButton(
                  key: const Key('calendar-edit-clear-contact'),
                  icon: Icons.person_remove_outlined,
                  tooltip: l.calendarClearContact,
                  onPressed: () => widget.onChanged(
                    f.copyWith(
                      contactName: '',
                      contactPhone: '',
                      clearContactId: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (contacts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              key: const Key('calendar-edit-choose-contact'),
              icon: const Icon(Icons.contacts_outlined),
              label: Text(l.calendarChooseContact),
              onPressed: () => _choose(contacts),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            key: const Key('calendar-edit-contact-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l.calendarContactNameLabel,
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => widget.onChanged(
              f.copyWith(contactName: v, clearContactId: true),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const Key('calendar-edit-contact-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l.calendarContactPhoneLabel,
              prefixIcon: const Icon(Icons.phone_outlined),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => widget.onChanged(
              f.copyWith(contactPhone: v, clearContactId: true),
            ),
          ),
        ),
      ],
    );
  }
}

/// In person / Phone / Video: the iOS segmented control on Apple platforms,
/// Material's elsewhere (like the kind control above it).
class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.mode, required this.onChanged});

  final AppointmentMode mode;
  final ValueChanged<AppointmentMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      AppointmentMode.inPerson: (l.calendarModeInPerson, Icons.place_outlined),
      AppointmentMode.phone: (l.calendarModePhone, Icons.phone_outlined),
      AppointmentMode.video: (l.calendarModeVideo, Icons.videocam_outlined),
    };
    Widget label(AppointmentMode m) =>
        Text(labels[m]!.$1, key: Key('appointment-mode-${m.name}'));
    if (_isApple(context)) {
      return SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<AppointmentMode>(
          groupValue: mode,
          children: {
            for (final m in AppointmentMode.values)
              m: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: label(m),
              ),
          },
          onValueChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
    }
    return SegmentedButton<AppointmentMode>(
      showSelectedIcon: false,
      segments: [
        for (final m in AppointmentMode.values)
          ButtonSegment(value: m, icon: Icon(labels[m]!.$2), label: label(m)),
      ],
      selected: {mode},
      onSelectionChanged: (s) => onChanged(s.single),
    );
  }
}
