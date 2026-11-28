import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/profiles/scan_profile.dart';
import '../domain/profiles/scan_profile_repository.dart';

/// Stores every profile as one JSON list under `docScan.profiles` (a synced
/// settings key). The value may come from another device or a newer build,
/// so loading never throws: bad JSON is an empty list and an entry that
/// fails to decode or has no id is skipped.
class PrefsScanProfileRepository implements ScanProfileRepository {
  PrefsScanProfileRepository({
    required SharedPreferences prefs,
    required ProfileUsageStore usage,
    required Future<void> Function() bumpLastModified,
    required Stream<void> changes,
  }) : _prefs = prefs,
       _usage = usage,
       _bump = bumpLastModified,
       _changes = changes;

  static const key = 'docScan.profiles';
  static const maxProfiles = 50;

  final SharedPreferences _prefs;
  final ProfileUsageStore _usage;
  final Future<void> Function() _bump;
  final Stream<void> _changes;
  final _local = StreamController<void>.broadcast();

  List<ScanProfile> _load() {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return [];
    }
    if (decoded is! List) return [];
    final out = <ScanProfile>[];
    for (final e in decoded) {
      if (e is! Map) continue;
      try {
        final p = ScanProfile.fromJson(Map<String, dynamic>.from(e));
        if (p.id.isNotEmpty) out.add(p);
      } catch (_) {}
    }
    return out;
  }

  Future<void> _save(List<ScanProfile> all) =>
      _prefs.setString(key, jsonEncode([for (final p in all) p.toJson()]));

  @override
  Future<List<ScanProfile>> forDocType(String docType) async => [
    for (final p in _load())
      if (p.docType == docType) p,
  ];

  @override
  Stream<List<ScanProfile>> watch(String docType) {
    late StreamController<List<ScanProfile>> c;
    StreamSubscription<void>? sub;
    StreamSubscription<void>? localSub;
    Future<void> emit() async {
      final list = await forDocType(docType);
      if (!c.isClosed) c.add(list);
    }

    c = StreamController<List<ScanProfile>>(
      onListen: () {
        unawaited(emit());
        sub = _changes.listen((_) => unawaited(emit()));
        localSub = _local.stream.listen((_) => unawaited(emit()));
      },
      onCancel: () async {
        await sub?.cancel();
        await localSub?.cancel();
        await c.close();
      },
    );
    return c.stream;
  }

  @override
  Future<void> upsert(ScanProfile profile) async {
    final all = _load();
    final i = all.indexWhere((p) => p.id == profile.id);
    if (i >= 0) {
      all[i] = profile;
    } else {
      all.add(profile);
    }
    if (all.length > maxProfiles) {
      final usage = await _usage.all();
      final candidates = [
        for (final p in all)
          if (p.id != profile.id) p,
      ];
      // Null lastUsed is the oldest; the stable sort keeps list order for ties.
      candidates.sort((a, b) {
        final x = usage[a.id]?.lastUsed;
        final y = usage[b.id]?.lastUsed;
        if (x == null && y == null) return 0;
        if (x == null) return -1;
        if (y == null) return 1;
        return x.compareTo(y);
      });
      final evict = candidates
          .take(all.length - maxProfiles)
          .map((p) => p.id)
          .toSet();
      all.removeWhere((p) => evict.contains(p.id));
      for (final id in evict) {
        await _usage.forget(id);
      }
    }
    await _save(all);
    _local.add(null);
    await _bump();
  }

  @override
  Future<void> delete(String id) async {
    final all = _load()..removeWhere((p) => p.id == id);
    await _save(all);
    await _usage.forget(id);
    _local.add(null);
    await _bump();
  }
}
