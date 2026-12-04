import 'dart:convert';

import '../domain/health_case.dart';

/// JSON for a health case note, in the house envelope:
/// `{"note":{"content":{"HealthCase":{"date":"yyyy-MM-dd", ...}}}}`.
/// The title is the note subject. Keys this build doesn't know are kept.
class HealthCaseCodec {
  const HealthCaseCodec._();

  static const _dateKey = 'date';
  static const _summaryKey = 'summary';
  static const _doctorKey = 'doctorContactId';
  static const _statusKey = 'status';
  static const _closedOnKey = 'closedOn';
  static const _fromKey = 'readingsFrom';
  static const _toKey = 'readingsTo';
  static const _known = {
    _dateKey,
    _summaryKey,
    _doctorKey,
    _statusKey,
    _closedOnKey,
    _fromKey,
    _toKey,
  };

  static String? _text(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();

  static DateTime? _readDay(Object? raw) {
    final parsed = raw is String ? DateTime.tryParse(raw) : null;
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> toMap(HealthCase c) => {
    // Preserved keys first, so a typed field overwrites them.
    ...c.extraFields,
    if (c.date != null) _dateKey: _day(c.date!),
    _summaryKey: ?_text(c.summary),
    _doctorKey: ?_text(c.doctorContactId),
    if (c.closed) _statusKey: 'closed',
    if (c.closed && c.closedOn != null) _closedOnKey: _day(c.closedOn!),
    if (c.readingsFrom != null && c.readingsTo != null) ...{
      _fromKey: _day(c.readingsFrom!),
      _toKey: _day(c.readingsTo!),
    },
  };

  /// The full note content for [c].
  static String encode(HealthCase c) => jsonEncode({
    'note': {
      'content': {'HealthCase': toMap(c)},
    },
  });

  /// Never throws: an unreadable body gives an empty open case, so one bad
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
    final closed = data[_statusKey] == 'closed';
    var from = _readDay(data[_fromKey]);
    var to = _readDay(data[_toKey]);
    if (from == null || to == null) {
      from = to = null;
    } else if (to.isBefore(from)) {
      (from, to) = (to, from);
    }
    final summary = data[_summaryKey];
    final doctor = data[_doctorKey];
    // Known keys whose value this build can't use (a status it doesn't know,
    // half a period, a close date on an open case) are kept as written, so a
    // newer build's data survives this build's save. A typed change still
    // overwrites them, since typed keys are written after the preserved ones.
    final status = data[_statusKey];
    final keepRaw = {
      if (status != null && status != 'open' && status != 'closed') _statusKey,
      if (from == null) ...[_fromKey, _toKey],
      if (!closed) _closedOnKey,
    };
    return HealthCase(
      id: id,
      title: subject,
      date: _readDay(data[_dateKey]),
      summary: summary is String ? _text(summary) : null,
      doctorContactId: doctor is String ? _text(doctor) : null,
      closed: closed,
      closedOn: closed ? _readDay(data[_closedOnKey]) : null,
      readingsFrom: from,
      readingsTo: to,
      extraFields: {
        for (final e in data.entries)
          if (!_known.contains(e.key) || keepRaw.contains(e.key))
            e.key: e.value,
      },
    );
  }
}
