import 'contact_duplicates.dart';
import 'entities/contact.dart';
import 'entities/contact_field.dart';

/// Single-value fields the user may have to choose between when merging.
enum MergeField {
  firstName,
  lastName,
  organizationName,
  englishName,
  company,
  jobTitle,
  department,
  website,
  birthday,
  relationship,
  notes,
  photo,
}

/// Kinds of list items (each can be unticked) on the merge screen.
enum MergeItemKind { phone, email, address }

/// The key that identifies a list item across both contacts: two entries
/// with the same key are one item.
String mergeItemKey(MergeItemKind kind, String raw) {
  final norm = switch (kind) {
    MergeItemKind.phone => normalizePhone(raw),
    MergeItemKind.email => normalizeEmail(raw),
    MergeItemKind.address => normalizeName(raw),
  };
  return '${kind.name}:${norm.isEmpty ? raw.trim() : norm}';
}

/// What the user chose on the merge screen.
class MergeDraft {
  const MergeDraft({
    required this.kept,
    required this.dropped,
    this.useDropped = const {},
    this.unticked = const {},
  });

  /// The contact whose id survives.
  final Contact kept;

  /// The contact that is folded in and then removed.
  final Contact dropped;

  /// Conflicting fields where the dropped contact's value wins.
  final Set<MergeField> useDropped;

  /// [mergeItemKey]s of list items to leave out, from either side.
  final Set<String> unticked;

  MergeDraft copyWith({
    Contact? kept,
    Contact? dropped,
    Set<MergeField>? useDropped,
    Set<String>? unticked,
  }) => MergeDraft(
    kept: kept ?? this.kept,
    dropped: dropped ?? this.dropped,
    useDropped: useDropped ?? this.useDropped,
    unticked: unticked ?? this.unticked,
  );
}

Object? mergeFieldValue(Contact c, MergeField f) => switch (f) {
  MergeField.firstName => c.firstName,
  MergeField.lastName => c.lastName,
  MergeField.organizationName => c.organizationName,
  MergeField.englishName => c.englishName,
  MergeField.company => c.company,
  MergeField.jobTitle => c.jobTitle,
  MergeField.department => c.department,
  MergeField.website => c.website,
  MergeField.birthday => c.birthday,
  MergeField.relationship => c.relationship,
  MergeField.notes => c.notes,
  MergeField.photo => c.photo,
};

bool _has(Object? v) {
  if (v == null) return false;
  if (v is String) return v.trim().isNotEmpty;
  if (v is ContactRelationship) {
    return v.category != RelationshipCategory.other ||
        (v.customLabel?.trim().isNotEmpty ?? false);
  }
  return true;
}

bool _same(Object? a, Object? b) {
  if (a is String && b is String) return a.trim() == b.trim();
  if (a is ContactRelationship && b is ContactRelationship) {
    return a.category == b.category &&
        (a.customLabel ?? '').trim() == (b.customLabel ?? '').trim();
  }
  return a == b;
}

/// Fields both contacts fill, with different values.
List<MergeField> conflicts(Contact a, Contact b) => [
  for (final f in MergeField.values)
    if (_has(mergeFieldValue(a, f)) &&
        _has(mergeFieldValue(b, f)) &&
        !_same(mergeFieldValue(a, f), mergeFieldValue(b, f)))
      f,
];

/// The merged contact: the kept id, per field the kept value unless the user
/// picked the dropped one, and a value only one side has is kept. Lists are
/// combined without repeats, less unticked items. Either "me" makes it "me".
Contact buildMerged(MergeDraft d) {
  final k = d.kept;
  final x = d.dropped;
  Object? pick(MergeField f) {
    final kv = mergeFieldValue(k, f);
    final xv = mergeFieldValue(x, f);
    if (d.useDropped.contains(f) && _has(xv)) return xv;
    return _has(kv) ? kv : (_has(xv) ? xv : kv);
  }

  List<T> combine<T>(
    List<T> a,
    List<T> b,
    MergeItemKind kind,
    String Function(T) raw,
  ) {
    final seen = <String>{};
    return [
      for (final item in [...a, ...b])
        if (!d.unticked.contains(mergeItemKey(kind, raw(item))) &&
            seen.add(mergeItemKey(kind, raw(item))))
          item,
    ];
  }

  final hubs = k.hubs == null && x.hubs == null
      ? null
      : <String>{...?k.hubs, ...?x.hubs}.toList();
  final extras = {...x.extraFields, ...k.extraFields}
    ..remove('mergedInto')
    ..remove('notDuplicateOf');

  return k
      .copyWith(
        firstName: pick(MergeField.firstName),
        lastName: pick(MergeField.lastName),
        organizationName: pick(MergeField.organizationName),
        englishName: pick(MergeField.englishName),
        company: pick(MergeField.company),
        jobTitle: pick(MergeField.jobTitle),
        department: pick(MergeField.department),
        website: pick(MergeField.website),
        birthday: pick(MergeField.birthday),
        relationship: pick(MergeField.relationship) as ContactRelationship,
        notes: pick(MergeField.notes),
        photo: pick(MergeField.photo),
        phones: combine<ContactPhone>(
          k.phones,
          x.phones,
          MergeItemKind.phone,
          (p) => p.number,
        ),
        emails: combine<ContactEmail>(
          k.emails,
          x.emails,
          MergeItemKind.email,
          (e) => e.address,
        ),
        addresses: combine<ContactAddress>(
          k.addresses,
          x.addresses,
          MergeItemKind.address,
          (a) => a.value,
        ),
        hubs: hubs,
        isSelf: k.isSelf || x.isSelf,
        remindBirthday: k.remindBirthday || x.remindBirthday,
        isActivated: true,
        extraFields: extras,
      )
      .withNotDuplicateOf(
        {
          ...k.notDuplicateOf,
          ...x.notDuplicateOf,
        }.where((id) => id != k.id && id != x.id).toList(),
      );
}

int _filled(Contact c) =>
    MergeField.values.where((f) => _has(mergeFieldValue(c, f))).length +
    c.phones.length +
    c.emails.length +
    c.addresses.length;

/// Which contact to keep by default: the "me" one, else the one with more
/// details, else [a].
Contact defaultKept(Contact a, Contact b) {
  if (a.isSelf != b.isSelf) return a.isSelf ? a : b;
  return _filled(b) > _filled(a) ? b : a;
}
