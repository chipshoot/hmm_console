/// How a policy came from renewing an earlier term: the earlier policy's note
/// uuid, plus the reminder settings its calendar entry had, so the renewed
/// term's entry starts with them. Calendar-free on purpose: the minutes are
/// turned into reminders by the dated source.
class PolicyRenewal {
  const PolicyRenewal({
    required this.fromUuid,
    this.reminderMinutes = const [],
    this.timeSensitive,
  });

  final String fromUuid;
  final List<int> reminderMinutes;
  final bool? timeSensitive;

  Map<String, Object?> toJson() => {
    'from': fromUuid,
    if (reminderMinutes.isNotEmpty) 'reminderMinutes': reminderMinutes,
    if (timeSensitive != null) 'timeSensitive': timeSensitive,
  };

  /// Null when [j] has no usable `from`.
  static PolicyRenewal? fromJson(Object? j) {
    if (j is! Map) return null;
    final from = j['from'];
    if (from is! String || from.isEmpty) return null;
    final raw = j['reminderMinutes'];
    final ts = j['timeSensitive'];
    return PolicyRenewal(
      fromUuid: from,
      reminderMinutes: raw is List
          ? [
              for (final m in raw)
                if (m is num) m.toInt(),
            ]
          : const [],
      timeSensitive: ts is bool ? ts : null,
    );
  }
}
