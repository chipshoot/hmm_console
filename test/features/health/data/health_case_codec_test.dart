import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/health/data/health_case_codec.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';

void main() {
  test('round-trips date and keeps unknown keys', () {
    final c = HealthCaseCodec.fromNote(
      id: 7,
      subject: 'Annual exam 2026',
      content:
          '{"note":{"content":{"HealthCase":{"date":"2026-03-14","doctor":"Dr Li"}}}}',
    );
    expect(c.id, 7);
    expect(c.title, 'Annual exam 2026');
    expect(c.date, DateTime(2026, 3, 14));
    expect(HealthCaseCodec.toMap(c.copyWith(title: 'X')), {
      'doctor': 'Dr Li',
      'date': '2026-03-14',
    });
  });

  test('malformed body reads as no date, never throws', () {
    final c = HealthCaseCodec.fromNote(
      id: 1,
      subject: 'Knee',
      content: 'not json',
    );
    expect(c.title, 'Knee');
    expect(c.date, isNull);
    expect(c.extraFields, isEmpty);
  });

  test('a null body or a bad date reads as no date', () {
    expect(
      HealthCaseCodec.fromNote(id: 1, subject: 'A', content: null).date,
      isNull,
    );
    expect(
      HealthCaseCodec.fromNote(
        id: 1,
        subject: 'A',
        content: '{"note":{"content":{"HealthCase":{"date":"soon"}}}}',
      ).date,
      isNull,
    );
  });

  test('copyWith can clear the date', () {
    final c = HealthCase(title: 'A', date: DateTime(2026, 1, 2));
    expect(c.copyWith(date: null).date, isNull);
    expect(c.copyWith(title: 'B').date, DateTime(2026, 1, 2));
    expect(HealthCaseCodec.toMap(c.copyWith(date: null)), isEmpty);
  });

  HealthCase read(String body) => HealthCaseCodec.fromNote(
    id: 1,
    subject: 'A',
    content: '{"note":{"content":{"HealthCase":$body}}}',
  );

  test('case details round-trip', () {
    final c = HealthCase(
      id: 3,
      title: 'Knee',
      date: DateTime(2026, 11, 1),
      summary: 'Left knee pain after running',
      doctorContactId: 'c-li',
      closed: true,
      closedOn: DateTime(2026, 11, 30),
      readingsFrom: DateTime(2026, 11, 1),
      readingsTo: DateTime(2026, 11, 30),
    );
    final map = HealthCaseCodec.toMap(c);
    expect(map['status'], 'closed');
    expect(map['closedOn'], '2026-11-30');
    expect(map['readingsFrom'], '2026-11-01');
    expect(map['readingsTo'], '2026-11-30');
    final back = HealthCaseCodec.fromNote(
      id: 3,
      subject: 'Knee',
      content: HealthCaseCodec.encode(c),
    );
    expect(back.summary, 'Left knee pain after running');
    expect(back.doctorContactId, 'c-li');
    expect(back.closed, isTrue);
    expect(back.closedOn, DateTime(2026, 11, 30));
    expect(back.readingsFrom, DateTime(2026, 11, 1));
    expect(back.readingsTo, DateTime(2026, 11, 30));
    expect(back.extraFields, isEmpty);
  });

  test('missing or unknown status is open', () {
    final c = read('{"status":"archived"}');
    expect(c.closed, isFalse);
    // Kept as written so a newer build's status survives (see below).
    expect(c.extraFields, {'status': 'archived'});
    expect(read('{}').closed, isFalse);
    expect(HealthCaseCodec.toMap(read('{}')), isNot(contains('status')));
  });

  test('one-ended period is no period', () {
    final c = read('{"readingsFrom":"2026-11-01"}');
    expect(c.readingsFrom, isNull);
    expect(c.readingsTo, isNull);
  });

  test('swapped period is sorted', () {
    final c = read('{"readingsFrom":"2026-11-30","readingsTo":"2026-11-01"}');
    expect(c.readingsFrom, DateTime(2026, 11, 1));
    expect(c.readingsTo, DateTime(2026, 11, 30));
  });

  test('blank summary is dropped', () {
    const c = HealthCase(title: 'A', summary: '  ', doctorContactId: '');
    final map = HealthCaseCodec.toMap(c);
    expect(map, isNot(contains('summary')));
    expect(map, isNot(contains('doctorContactId')));
  });

  test('known keys never leak into extraFields', () {
    final c = read(
      '{"summary":"s","doctorContactId":"d","status":"closed",'
      '"closedOn":"2026-11-30","readingsFrom":"2026-11-01",'
      '"readingsTo":"2026-11-30","date":"2026-11-01","x":1}',
    );
    expect(c.extraFields, {'x': 1});
    // A cleared field is not revived from the preserved keys.
    expect(HealthCaseCodec.toMap(c.copyWith(summary: null)), {
      'x': 1,
      'date': '2026-11-01',
      'doctorContactId': 'd',
      'status': 'closed',
      'closedOn': '2026-11-30',
      'readingsFrom': '2026-11-01',
      'readingsTo': '2026-11-30',
    });
  });

  test('withClosed sets, keeps and clears closedOn', () {
    const open = HealthCase(title: 'A');
    final closed = open.withClosed(true, DateTime(2026, 12, 3, 15));
    expect(closed.closed, isTrue);
    expect(closed.closedOn, DateTime(2026, 12, 3));
    final again = closed.withClosed(true, DateTime(2026, 12, 5));
    expect(again.closedOn, DateTime(2026, 12, 3));
    final reopened = again.withClosed(false, DateTime(2026, 12, 6));
    expect(reopened.closed, isFalse);
    expect(reopened.closedOn, isNull);
  });

  test('copyWith keeps details unless named', () {
    final c = HealthCase(
      title: 'A',
      summary: 's',
      doctorContactId: 'd',
      readingsFrom: DateTime(2026, 11, 1),
      readingsTo: DateTime(2026, 11, 30),
    );
    final t = c.copyWith(title: 'B');
    expect(t.summary, 's');
    expect(t.doctorContactId, 'd');
    expect(t.readingsFrom, DateTime(2026, 11, 1));
    final cleared = c.copyWith(readingsFrom: null, readingsTo: null);
    expect(cleared.readingsFrom, isNull);
    expect(cleared.readingsTo, isNull);
  });

  test('values this build cannot read survive a save', () {
    final archived = read('{"status":"archived"}');
    expect(HealthCaseCodec.toMap(archived)['status'], 'archived');
    final oneEnd = read('{"readingsFrom":"2026-11-01"}');
    expect(HealthCaseCodec.toMap(oneEnd)['readingsFrom'], '2026-11-01');
    final openWithDate = read('{"closedOn":"2026-11-30"}');
    expect(HealthCaseCodec.toMap(openWithDate)['closedOn'], '2026-11-30');
    // A typed change still wins: closing writes "closed".
    final closedNow = archived.withClosed(true, DateTime(2026, 12, 3));
    expect(HealthCaseCodec.toMap(closedNow)['status'], 'closed');
    // Setting a period replaces the half-written one.
    final period = oneEnd.copyWith(
      readingsFrom: DateTime(2026, 10, 1),
      readingsTo: DateTime(2026, 10, 31),
    );
    expect(HealthCaseCodec.toMap(period)['readingsFrom'], '2026-10-01');
    expect(HealthCaseCodec.toMap(period)['readingsTo'], '2026-10-31');
  });
}
