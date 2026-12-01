import 'dart:convert';

import '../domain/health_case.dart';

/// JSON for a health case note, in the house envelope:
/// `{"note":{"content":{"HealthCase":{"date":"yyyy-MM-dd", ...}}}}`.
/// The title is the note subject. Keys this build doesn't know are kept.
class HealthCaseCodec {
  const HealthCaseCodec._();

  static const _dateKey = 'date';

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> toMap(HealthCase c) => {
    // Preserved keys first, so a typed field overwrites them.
    ...c.extraFields,
    if (c.date != null) _dateKey: _day(c.date!),
  };

  /// The full note content for [c].
  static String encode(HealthCase c) => jsonEncode({
    'note': {
      'content': {'HealthCase': toMap(c)},
    },
  });

  /// Never throws: an unreadable body gives a case with no date, so one bad
  /// note can't break the list.
  static HealthCase fromNote({
    required int id,
    required String subject,
    required String? content,
  }) {
    Map<String, dynamic> data = const {};
    if (content != null) {
      try {
        final m =
            (jsonDecode(content) as Map)['note']?['content']?['HealthCase'];
        if (m is Map) data = m.cast<String, dynamic>();
      } catch (_) {
        // Unreadable: treated as empty.
      }
    }
    final raw = data[_dateKey];
    final parsed = raw is String ? DateTime.tryParse(raw) : null;
    return HealthCase(
      id: id,
      title: subject,
      date: parsed == null
          ? null
          : DateTime(parsed.year, parsed.month, parsed.day),
      extraFields: {
        for (final e in data.entries)
          if (e.key != _dateKey) e.key: e.value,
      },
    );
  }
}
