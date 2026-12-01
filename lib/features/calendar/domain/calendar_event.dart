import 'dart:convert';

import 'appointment.dart';
import 'event_time.dart';

export 'appointment.dart';

enum EventStatus { active, cancelled }

enum EventSource { manual, subsystem, assistant }

enum OccurrenceStatus { done, skipped, cancelled, moved }

enum ReminderChannel { device, email }

bool _jsonEq(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

class Reminder {
  const Reminder({
    required this.minutesBefore,
    this.channel = ReminderChannel.device,
    this.extraFields = const {},
  });

  final int minutesBefore;
  final ReminderChannel channel;
  final Map<String, Object?> extraFields;

  Reminder copyWith({int? minutesBefore, ReminderChannel? channel}) => Reminder(
    minutesBefore: minutesBefore ?? this.minutesBefore,
    channel: channel ?? this.channel,
    extraFields: extraFields,
  );

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.minutesBefore == minutesBefore &&
      other.channel == channel &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(minutesBefore, channel);
}

class EventOwner {
  const EventOwner({
    required this.subsystem,
    this.noteUuid,
    this.extraFields = const {},
  });

  final String subsystem;
  final String? noteUuid;
  final Map<String, Object?> extraFields;

  @override
  bool operator ==(Object other) =>
      other is EventOwner &&
      other.subsystem == subsystem &&
      other.noteUuid == noteUuid &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(subsystem, noteUuid);
}

class OccurrenceOverride {
  const OccurrenceOverride({
    required this.originalStart,
    required this.status,
    this.movedTo,
    this.extraFields = const {},
  });

  final EventTime originalStart;
  final OccurrenceStatus status;
  final EventTime? movedTo;

  /// Unknown keys of this override object, written back (a per-occurrence
  /// title is `extraFields['title']`).
  final Map<String, Object?> extraFields;

  OccurrenceOverride copyWith({
    OccurrenceStatus? status,
    EventTime? movedTo,
    Map<String, Object?>? extraFields,
  }) => OccurrenceOverride(
    originalStart: originalStart,
    status: status ?? this.status,
    movedTo: movedTo ?? this.movedTo,
    extraFields: extraFields ?? this.extraFields,
  );

  @override
  bool operator ==(Object other) =>
      other is OccurrenceOverride &&
      other.originalStart == originalStart &&
      other.status == status &&
      other.movedTo == movedTo &&
      _jsonEq(other.extraFields, extraFields);

  @override
  int get hashCode => Object.hash(originalStart, status, movedTo);
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.updatedAt,
    this.schemaVersion = 1,
    this.notes,
    this.end,
    this.rrule,
    this.reminders = const [],
    this.owner,
    this.status = EventStatus.active,
    this.source = EventSource.manual,
    this.draft = false,
    this.timeSensitive = false,
    this.occurrences = const [],
    this.kind = EventKind.general,
    this.location,
    this.contact,
    this.appointmentMode = AppointmentMode.inPerson,
    this.meeting,
    this.extraFields = const {},
    this.rawKnownValues = const {},
    this.unreadableEntries = const {},
  });

  final String id;
  final int schemaVersion;
  final String title;
  final String? notes;
  final EventTime start;
  final EventTime? end;

  /// RFC 5545 RRULE subset as a string; null = one-off.
  final String? rrule;
  final List<Reminder> reminders;
  final EventOwner? owner;
  final EventStatus status;
  final EventSource source;
  final bool draft;

  /// Reminders for this event are Time Sensitive on iOS.
  final bool timeSensitive;
  final List<OccurrenceOverride> occurrences;
  final DateTime updatedAt;

  /// General (default) or appointment; see `appointment.dart`.
  final EventKind kind;

  /// Appointment place; null when none.
  final AppointmentLocation? location;

  /// Appointment contact; null when none.
  final AppointmentContact? contact;

  /// How the appointment happens (in person, phone, video).
  final AppointmentMode appointmentMode;

  /// How to join a video appointment; null when none.
  final AppointmentMeeting? meeting;

  /// Unknown top-level keys, written back untouched.
  final Map<String, Object?> extraFields;

  /// Known keys whose stored value had the wrong type; see `CalendarEventCodec`.
  final Map<String, Object?> rawKnownValues;

  /// List entries (`reminders`, `occurrences`) that could not be decoded,
  /// kept verbatim and re-emitted after the readable ones.
  final Map<String, List<Object?>> unreadableEntries;

  CalendarEvent copyWith({
    String? title,
    String? notes,
    bool clearNotes = false,
    EventTime? start,
    EventTime? end,
    bool clearEnd = false,
    String? rrule,
    bool clearRrule = false,
    List<Reminder>? reminders,
    EventOwner? owner,
    bool clearOwner = false,
    EventStatus? status,
    EventSource? source,
    bool? draft,
    bool? timeSensitive,
    List<OccurrenceOverride>? occurrences,
    DateTime? updatedAt,
    EventKind? kind,
    AppointmentLocation? location,
    bool clearLocation = false,
    AppointmentContact? contact,
    bool clearContact = false,
    AppointmentMode? appointmentMode,
    AppointmentMeeting? meeting,
    bool clearMeeting = false,
    Map<String, Object?>? extraFields,
  }) => CalendarEvent(
    id: id,
    schemaVersion: schemaVersion,
    title: title ?? this.title,
    notes: clearNotes ? null : (notes ?? this.notes),
    start: start ?? this.start,
    end: clearEnd ? null : (end ?? this.end),
    rrule: clearRrule ? null : (rrule ?? this.rrule),
    reminders: reminders ?? this.reminders,
    owner: clearOwner ? null : (owner ?? this.owner),
    status: status ?? this.status,
    source: source ?? this.source,
    draft: draft ?? this.draft,
    timeSensitive: timeSensitive ?? this.timeSensitive,
    occurrences: occurrences ?? this.occurrences,
    updatedAt: updatedAt ?? this.updatedAt,
    kind: kind ?? this.kind,
    location: clearLocation ? null : (location ?? this.location),
    contact: clearContact ? null : (contact ?? this.contact),
    appointmentMode: appointmentMode ?? this.appointmentMode,
    meeting: clearMeeting ? null : (meeting ?? this.meeting),
    extraFields: extraFields ?? this.extraFields,
    rawKnownValues: rawKnownValues,
    unreadableEntries: unreadableEntries,
  );

  @override
  bool operator ==(Object other) =>
      other is CalendarEvent &&
      other.id == id &&
      other.schemaVersion == schemaVersion &&
      other.title == title &&
      other.notes == notes &&
      other.start == start &&
      other.end == end &&
      other.rrule == rrule &&
      _listEq(other.reminders, reminders) &&
      other.owner == owner &&
      other.status == status &&
      other.source == source &&
      other.draft == draft &&
      other.timeSensitive == timeSensitive &&
      _listEq(other.occurrences, occurrences) &&
      other.updatedAt.isAtSameMomentAs(updatedAt) &&
      other.kind == kind &&
      other.location == location &&
      other.contact == contact &&
      other.appointmentMode == appointmentMode &&
      other.meeting == meeting &&
      _jsonEq(other.extraFields, extraFields) &&
      _jsonEq(other.rawKnownValues, rawKnownValues) &&
      _jsonEq(other.unreadableEntries, unreadableEntries);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    notes,
    start,
    end,
    rrule,
    Object.hashAll(reminders),
    owner,
    status,
    source,
    draft,
    timeSensitive,
    Object.hashAll(occurrences),
    updatedAt.microsecondsSinceEpoch,
    kind,
    location,
    contact,
    appointmentMode,
    meeting,
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
