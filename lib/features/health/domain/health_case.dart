const Object _unset = Object();

/// A health case, such as "Annual exam 2026": everything about one health
/// matter is attached to it (notes, appointments, documents on its notes,
/// and a glucose readings period). Stored as one note: the title is the note
/// subject.
class HealthCase {
  const HealthCase({
    this.id,
    required this.title,
    this.date,
    this.summary,
    this.doctorContactId,
    this.closed = false,
    this.closedOn,
    this.readingsFrom,
    this.readingsTo,
    this.extraFields = const {},
  });

  /// The backing note's id; null before the first save.
  final int? id;
  final String title;
  final DateTime? date;

  /// What the case is about.
  final String? summary;

  /// The contact id of the case's doctor.
  final String? doctorContactId;

  /// A closed case is finished; it sorts after open ones.
  final bool closed;

  /// The day the case was closed; null while open.
  final DateTime? closedOn;

  /// The glucose readings period, both ends or neither (wall dates).
  final DateTime? readingsFrom;
  final DateTime? readingsTo;

  /// Keys this build doesn't know, kept so a newer build's fields survive.
  final Map<String, dynamic> extraFields;

  HealthCase copyWith({
    String? title,
    Object? date = _unset,
    Object? summary = _unset,
    Object? doctorContactId = _unset,
    bool? closed,
    Object? closedOn = _unset,
    Object? readingsFrom = _unset,
    Object? readingsTo = _unset,
  }) => HealthCase(
    id: id,
    title: title ?? this.title,
    date: identical(date, _unset) ? this.date : date as DateTime?,
    summary: identical(summary, _unset) ? this.summary : summary as String?,
    doctorContactId: identical(doctorContactId, _unset)
        ? this.doctorContactId
        : doctorContactId as String?,
    closed: closed ?? this.closed,
    closedOn: identical(closedOn, _unset)
        ? this.closedOn
        : closedOn as DateTime?,
    readingsFrom: identical(readingsFrom, _unset)
        ? this.readingsFrom
        : readingsFrom as DateTime?,
    readingsTo: identical(readingsTo, _unset)
        ? this.readingsTo
        : readingsTo as DateTime?,
    extraFields: extraFields,
  );

  /// Closing stamps [today]'s date (an already closed case keeps its date);
  /// reopening clears it.
  HealthCase withClosed(bool closed, DateTime today) => copyWith(
    closed: closed,
    closedOn: closed
        ? (this.closed && closedOn != null
              ? closedOn
              : DateTime(today.year, today.month, today.day))
        : null,
  );
}
