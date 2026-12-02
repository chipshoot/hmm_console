import 'package:flutter/foundation.dart';

import '../../../../core/llm/contract/contract.dart';
import '../../../../core/llm/llm_client.dart';
import '../../../calendar/domain/calendar_event.dart';
import '../../domain/appointments/appointment_sheet_type.dart';
import '../llm_receipt_extractor.dart' show defaultReceiptCompress;

const appointmentSheetLlmPrompt =
    'Read this appointment letter or sheet from a hospital, clinic or '
    "doctor's office. Fill only what is printed; leave anything absent null. "
    "The letter is addressed to a patient: the patient's own name, mailing "
    'address and phone are NOT the appointment place or contact — never put '
    'them in address, phone or doctor. address is where the patient must go '
    '(the clinic or hospital street address) on one line; whereInside is '
    'building, floor, room, wing or desk. date is the appointment date as '
    'yyyy-MM-dd (not the letter date or a birth date); time is the start as '
    '24-hour HH:mm (not an arrival time). title is the clinic, department or '
    'test name. doctor is the physician seeing the patient. phone is the '
    "clinic's number for questions, not a fax. arriveEarlyMinutes is how "
    'many minutes early to arrive. mode is inPerson, phone or video. '
    'meetingLink is a video link. instructions are preparation notes '
    '(fasting, what to bring), short.';

Map<String, Object?> _nullable(String type) => {
  'type': [type, 'null'],
};

const _fields = [
  'date',
  'time',
  'title',
  'doctor',
  'phone',
  'address',
  'whereInside',
  'arriveEarlyMinutes',
  'mode',
  'meetingLink',
  'instructions',
];

/// Strict compatible: every property required, optionals nullable.
final appointmentSheetLlmSchema = LlmJsonSchema(
  name: 'record_appointment_sheet',
  schema: {
    'type': 'object',
    'additionalProperties': false,
    'properties': {
      for (final f in _fields)
        f: _nullable(f == 'arriveEarlyMinutes' ? 'integer' : 'string'),
    },
    'required': _fields,
  },
);

/// Reads an appointment letter with the user's own AI provider (purpose
/// `appointments`). Only ever called after the user taps Read with AI for
/// this letter, so the request is not marked sensitive: that tap is the
/// user's choice to send it. [LlmException]s propagate, so the caller can
/// ask for consent.
class LlmAppointmentSheetReader {
  LlmAppointmentSheetReader(
    this._client, {
    Future<Uint8List> Function(Uint8List)? compress,
  }) : _compress = compress ?? defaultReceiptCompress;

  final LlmClient _client;
  final Future<Uint8List> Function(Uint8List) _compress;

  Future<AppointmentSheetDraft?> read(
    Uint8List bytes,
    String contentType,
  ) async {
    final part = contentType == 'application/pdf'
        ? DocumentPart(bytes) as LlmPart
        : ImagePart(await _compress(bytes), 'image/jpeg');
    final response = await _client.complete(
      LlmRequest(
        system: appointmentSheetLlmPrompt,
        messages: [
          LlmMessage(role: LlmRole.user, parts: [part]),
        ],
        responseSchema: appointmentSheetLlmSchema,
        containsSensitive: false,
        maxTokens: 1024,
      ),
      purpose: 'appointments',
    );
    final json = response.json;
    if (json == null) throw const LlmBadResponse('no json');
    final d = _fromJson(json);
    return d.isEmpty ? null : d;
  }

  static AppointmentSheetDraft _fromJson(Map<String, Object?> j) {
    String? str(Object? v) {
      final s = v is String ? v.trim() : null;
      return s == null || s.isEmpty ? null : s;
    }

    DateTime? start;
    final date = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})$',
    ).firstMatch(str(j['date']) ?? '');
    if (date != null) {
      final y = int.parse(date[1]!), m = int.parse(date[2]!);
      final d = int.parse(date[3]!);
      final day = DateTime(y, m, d);
      if (day.month == m && day.day == d) {
        final t = RegExp(
          r'^(\d{1,2}):(\d{2})$',
        ).firstMatch(str(j['time']) ?? '');
        final h = t == null ? null : int.parse(t[1]!);
        final min = t == null ? null : int.parse(t[2]!);
        start = h != null && h < 24 && min! < 60
            ? DateTime(y, m, d, h, min)
            : day;
      }
    }
    final early = j['arriveEarlyMinutes'];
    return AppointmentSheetDraft(
      start: start,
      title: str(j['title']),
      doctor: str(j['doctor']),
      phone: str(j['phone']),
      address: str(j['address']),
      whereInside: str(j['whereInside']),
      arriveEarlyMinutes: early is int && early > 0 && early <= 180
          ? early
          : null,
      mode: switch (j['mode']) {
        'inPerson' => AppointmentMode.inPerson,
        'phone' => AppointmentMode.phone,
        'video' => AppointmentMode.video,
        _ => null,
      },
      meetingLink: str(j['meetingLink']),
      instructions: str(j['instructions']),
    );
  }
}
