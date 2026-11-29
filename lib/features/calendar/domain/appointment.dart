import 'dart:convert';

import 'calendar_event.dart';

/// What an event is. A missing or unknown stored value reads as [general]
/// (the unknown value is kept by the codec and written back).
enum EventKind { general, appointment }

bool _jsonEq(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

/// Where an appointment is: free text, exactly as typed or picked.
class AppointmentLocation {
  const AppointmentLocation({required this.text, this.extraFields = const {}});

  final String text;

  /// Unknown keys inside `location`, written back untouched.
  final Map<String, Object?> extraFields;

  @override
  bool operator ==(Object other) =>
      other is AppointmentLocation &&
      other.text == text &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => text.hashCode;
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

/// The reminder notification body for an appointment:
/// "<location> · <contact name>", either part left out when empty; null for
/// other kinds or when both are empty.
String? appointmentReminderBody(CalendarEvent e) {
  if (e.kind != EventKind.appointment) return null;
  final parts = [
    e.location?.text.trim() ?? '',
    e.contact?.name.trim() ?? '',
  ].where((p) => p.isNotEmpty);
  return parts.isEmpty ? null : parts.join(' · ');
}
