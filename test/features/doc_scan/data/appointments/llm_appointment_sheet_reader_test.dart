import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/doc_scan/data/appointments/llm_appointment_sheet_reader.dart';

class _FakeClient implements LlmClient {
  _FakeClient(this.json);
  final Map<String, Object?>? json;
  final requests = <LlmRequest>[];
  String? purpose;

  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) async {
    requests.add(r);
    this.purpose = purpose;
    return LlmResponse(text: '{}', json: json, stopReason: LlmStopReason.end);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<Uint8List> _noCompress(Uint8List b) async => b;

void main() {
  test('the reply maps to a draft', () async {
    final client = _FakeClient({
      'date': '2026-12-10',
      'time': '14:30',
      'title': 'Fracture Clinic',
      'doctor': 'Dr. Sarah Wong',
      'phone': '416-555-0100',
      'address': '600 University Ave, Toronto ON M5G 1X5',
      'whereInside': 'Floor 3, Room 312',
      'arriveEarlyMinutes': 15,
      'mode': 'inPerson',
      'meetingLink': null,
      'instructions': 'Bring your health card.',
    });
    final d = await LlmAppointmentSheetReader(
      client,
      compress: _noCompress,
    ).read(Uint8List(4), 'image/jpeg');
    expect(d!.start, DateTime(2026, 12, 10, 14, 30));
    expect(d.title, 'Fracture Clinic');
    expect(d.doctor, 'Dr. Sarah Wong');
    expect(d.phone, '416-555-0100');
    expect(d.address, '600 University Ave, Toronto ON M5G 1X5');
    expect(d.whereInside, 'Floor 3, Room 312');
    expect(d.arriveEarlyMinutes, 15);
    expect(d.mode, AppointmentMode.inPerson);
    expect(d.instructions, 'Bring your health card.');
    expect(client.purpose, 'appointments');
    final r = client.requests.single;
    expect(r.responseSchema, isNotNull);
    expect(r.hasImages, isTrue);
    expect(r.system, contains("patient's own"));
  });

  test('a date without a time, a video link, junk values', () async {
    final d = await LlmAppointmentSheetReader(
      _FakeClient({
        'date': '2026-12-10',
        'time': null,
        'title': ' ',
        'mode': 'video',
        'meetingLink': 'https://zoom.us/j/1',
        'arriveEarlyMinutes': -5,
      }),
      compress: _noCompress,
    ).read(Uint8List(4), 'image/jpeg');
    expect(d!.start, DateTime(2026, 12, 10));
    expect(d.title, isNull);
    expect(d.mode, AppointmentMode.video);
    expect(d.meetingLink, 'https://zoom.us/j/1');
    expect(d.arriveEarlyMinutes, isNull);
  });

  test('nothing useful, or no JSON', () async {
    expect(
      await LlmAppointmentSheetReader(
        _FakeClient({'date': 'soon'}),
        compress: _noCompress,
      ).read(Uint8List(4), 'image/jpeg'),
      isNull,
    );
    expect(
      () => LlmAppointmentSheetReader(
        _FakeClient(null),
        compress: _noCompress,
      ).read(Uint8List(4), 'image/jpeg'),
      throwsA(isA<LlmBadResponse>()),
    );
  });
}
