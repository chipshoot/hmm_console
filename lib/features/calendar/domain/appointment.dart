import 'dart:convert';

import 'calendar_event.dart';

/// What an event is. A missing or unknown stored value reads as [general]
/// (the unknown value is kept by the codec and written back).
enum EventKind { general, appointment }

/// How an appointment happens. A missing or unknown stored value reads as
/// [inPerson] (the unknown value is kept by the codec and written back).
enum AppointmentMode { inPerson, phone, video }

/// The minutes-early choices the editor offers.
const arriveEarlyChoices = <int>[0, 10, 15, 20, 30, 45, 60];

bool _jsonEq(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

/// Where an appointment is: free text, exactly as typed or picked, plus
/// where inside (building, floor, room) and how early to arrive.
class AppointmentLocation {
  const AppointmentLocation({
    required this.text,
    this.detail,
    this.arriveEarlyMinutes,
    this.extraFields = const {},
  });

  final String text;

  /// "Where inside", e.g. "Building B, 3rd floor, Room 312".
  final String? detail;

  /// Arrive this many minutes early (display only).
  final int? arriveEarlyMinutes;

  /// Unknown keys inside `location`, written back untouched.
  final Map<String, Object?> extraFields;

  @override
  bool operator ==(Object other) =>
      other is AppointmentLocation &&
      other.text == text &&
      other.detail == detail &&
      other.arriveEarlyMinutes == arriveEarlyMinutes &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(text, detail, arriveEarlyMinutes);
}

/// How to join a video appointment: a link and a note (meeting ID,
/// passcode, dial-in number).
class AppointmentMeeting {
  const AppointmentMeeting({
    required this.link,
    this.note,
    this.extraFields = const {},
  });

  final String link;
  final String? note;

  /// Unknown keys inside `meeting`, written back untouched.
  final Map<String, Object?> extraFields;

  /// The link, when it is one a browser can open (http or https).
  Uri? get joinUri {
    final u = Uri.tryParse(link.trim());
    return u != null &&
            (u.scheme == 'http' || u.scheme == 'https') &&
            u.host.isNotEmpty
        ? u
        : null;
  }

  @override
  bool operator ==(Object other) =>
      other is AppointmentMeeting &&
      other.link == link &&
      other.note == note &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(link, note);
}

/// Who an appointment is with. [name] and [phone] are a copy taken when the
/// contact was picked (or what was typed), so the event still shows them when
/// the linked contact ([contactId]) is gone or not synced yet.
class AppointmentContact {
  const AppointmentContact({
    this.contactId,
    required this.name,
    this.phone,
    this.extraFields = const {},
  });

  final String? contactId;
  final String name;
  final String? phone;

  /// Unknown keys inside `contact`, written back untouched.
  final Map<String, Object?> extraFields;

  AppointmentContact copyWith({String? name, String? phone}) =>
      AppointmentContact(
        contactId: contactId,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        extraFields: extraFields,
      );

  @override
  bool operator ==(Object other) =>
      other is AppointmentContact &&
      other.contactId == contactId &&
      other.name == name &&
      other.phone == phone &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(contactId, name, phone);
}

/// The reminder notification body for an appointment, by type (no words,
/// since the reminder plan has no translations):
/// - in person: place · where inside · contact name;
/// - phone: contact name · phone;
/// - video: contact name · meeting host (e.g. zoom.us).
/// Empty parts are left out; null for other kinds or when all are empty.
String? appointmentReminderBody(CalendarEvent e) {
  if (e.kind != EventKind.appointment) return null;
  final name = e.contact?.name.trim() ?? '';
  final parts = switch (e.appointmentMode) {
    AppointmentMode.inPerson => [
      e.location?.text.trim() ?? '',
      e.location?.detail?.trim() ?? '',
      name,
    ],
    AppointmentMode.phone => [name, e.contact?.phone?.trim() ?? ''],
    // The host only: a full link can carry a passcode onto the lock screen.
    AppointmentMode.video => [name, e.meeting?.joinUri?.host ?? ''],
  }.where((p) => p.isNotEmpty);
  return parts.isEmpty ? null : parts.join(' · ');
}
