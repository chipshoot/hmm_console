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
}
