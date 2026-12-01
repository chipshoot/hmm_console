const Object _unset = Object();

/// A health case, such as "Annual exam 2026": everything about one health
/// matter (its notes now; appointments and results in later steps) is
/// attached to it. Stored as one note: the title is the note subject.
class HealthCase {
  const HealthCase({
    this.id,
    required this.title,
    this.date,
    this.extraFields = const {},
  });

  /// The backing note's id; null before the first save.
  final int? id;
  final String title;
  final DateTime? date;

  /// Keys this build doesn't know, kept so a newer build's fields survive.
  final Map<String, dynamic> extraFields;

  HealthCase copyWith({String? title, Object? date = _unset}) => HealthCase(
    id: id,
    title: title ?? this.title,
    date: identical(date, _unset) ? this.date : date as DateTime?,
    extraFields: extraFields,
  );
}
