import 'entities/contact.dart';

/// Why two contacts look like the same person.
///
/// [unfinished]: a merge was started (the dropped contact names the kept one)
/// but did not finish; offered again so it can be completed.
enum DuplicateReason { unfinished, bothMe, phone, email, name }

/// Two contacts that may be one person. [a] came first in the input.
class DuplicatePair {
  const DuplicatePair(this.a, this.b, this.reasons);

  final Contact a;
  final Contact b;
  final Set<DuplicateReason> reasons;
}

/// Stored markers for duplicates, kept in the contact JSON's unknown keys so
/// older builds carry them through untouched.
extension ContactDuplicateMarkers on Contact {
  /// Contacts the user said are not the same person as this one.
  List<String> get notDuplicateOf {
    final v = extraFields['notDuplicateOf'];
    return v is List ? v.whereType<String>().toList() : const [];
  }

  /// The contact this one was merged into, or null.
  String? get mergedInto {
    final v = extraFields['mergedInto'];
    return v is String && v.isNotEmpty ? v : null;
  }

  Contact withNotDuplicateOf(List<String> ids) {
    final next = Map<String, dynamic>.from(extraFields);
    final clean = {...ids}..remove(id);
    if (clean.isEmpty) {
      next.remove('notDuplicateOf');
    } else {
      next['notDuplicateOf'] = clean.toList()..sort();
    }
    return copyWith(extraFields: next);
  }

  Contact withMergedInto(String? keptId) {
    final next = Map<String, dynamic>.from(extraFields);
    if (keptId == null || keptId.isEmpty) {
      next.remove('mergedInto');
    } else {
      next['mergedInto'] = keptId;
    }
    return copyWith(extraFields: next);
  }
}

/// Digits only; the last 10 when longer, so "+1 416…" equals "416…".
String normalizePhone(String raw) {
  final d = raw.replaceAll(RegExp(r'\D'), '');
  return d.length > 10 ? d.substring(d.length - 10) : d;
}

String normalizeEmail(String raw) => raw.trim().toLowerCase();

String normalizeName(String raw) =>
    raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Every pair of active contacts that may be one person: both "me", a shared
/// phone or email, or the same display name. A pair either side dismissed
/// with "Not the same person" is left out. Both-"me" pairs come first.
List<DuplicatePair> findDuplicatePairs(List<Contact> contacts) {
  final list = [
    for (final c in contacts)
      if (c.isActivated) c,
  ];
  final reasons = <(int, int), Set<DuplicateReason>>{};

  void addBucket(List<int> idx, DuplicateReason r) {
    for (var i = 0; i < idx.length; i++) {
      for (var j = i + 1; j < idx.length; j++) {
        reasons.putIfAbsent((idx[i], idx[j]), () => {}).add(r);
      }
    }
  }

  final phones = <String, List<int>>{};
  final emails = <String, List<int>>{};
  final names = <String, List<int>>{};
  final selves = <int>[];
  for (var i = 0; i < list.length; i++) {
    final c = list[i];
    if (c.isSelf) selves.add(i);
    final ps = {for (final p in c.phones) normalizePhone(p.number)}..remove('');
    for (final k in ps) {
      phones.putIfAbsent(k, () => []).add(i);
    }
    final es = {for (final e in c.emails) normalizeEmail(e.address)}
      ..remove('');
    for (final k in es) {
      emails.putIfAbsent(k, () => []).add(i);
    }
    final n = normalizeName(c.displayName);
    if (n.isNotEmpty) names.putIfAbsent(n, () => []).add(i);
  }
  addBucket(selves, DuplicateReason.bothMe);
  final index = {for (var i = 0; i < list.length; i++) list[i].id: i};
  for (var i = 0; i < list.length; i++) {
    final j = index[list[i].mergedInto];
    if (j == null || j == i) continue;
    final key = i < j ? (i, j) : (j, i);
    reasons.putIfAbsent(key, () => {}).add(DuplicateReason.unfinished);
  }
  for (final b in phones.values) {
    addBucket(b, DuplicateReason.phone);
  }
  for (final b in emails.values) {
    addBucket(b, DuplicateReason.email);
  }
  for (final b in names.values) {
    addBucket(b, DuplicateReason.name);
  }

  final out = <DuplicatePair>[];
  reasons.forEach((k, r) {
    final a = list[k.$1];
    final b = list[k.$2];
    final dismissed =
        a.notDuplicateOf.contains(b.id) || b.notDuplicateOf.contains(a.id);
    if (dismissed && !r.contains(DuplicateReason.unfinished)) return;
    out.add(DuplicatePair(a, b, r));
  });
  out.sort((x, y) {
    int rank(DuplicatePair p) => p.reasons.contains(DuplicateReason.unfinished)
        ? 0
        : p.reasons.contains(DuplicateReason.bothMe)
        ? 1
        : 2;
    final mx = rank(x);
    final my = rank(y);
    if (mx != my) return mx - my;
    final n = normalizeName(
      x.a.displayName,
    ).compareTo(normalizeName(y.a.displayName));
    if (n != 0) return n;
    return '${x.a.id}${x.b.id}'.compareTo('${y.a.id}${y.b.id}');
  });
  return out;
}

/// Merged-away contact id -> the contact it went into, from every stored
/// contact (removed ones included).
Map<String, String> mergeAliases(Iterable<Contact> all) => {
  for (final c in all)
    if (!c.isActivated && c.mergedInto != null) c.id: c.mergedInto!,
};

/// [id], or the contact it was merged into (following a few hops; a cycle
/// stops rather than loops).
String followMerges(String id, Map<String, String> aliases) {
  var cur = id;
  for (var hops = 0; hops < 5; hops++) {
    final next = aliases[cur];
    if (next == null || next == id) break;
    cur = next;
  }
  return cur;
}
