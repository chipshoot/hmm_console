import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/profiles/scan_profile.dart';
import '../domain/profiles/scan_profile_repository.dart';

/// Per-device profile counters, one prefs key per profile. Never synced:
/// it does not bump lastModified and never touches `docScan.profiles`.
class PrefsProfileUsageStore implements ProfileUsageStore {
  PrefsProfileUsageStore(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'docScan.usage.';

  ProfileUsage? _read(String id) {
    final raw = _prefs.getString('$_prefix$id');
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, dynamic>) return ProfileUsage.fromJson(j);
    } catch (_) {}
    return null;
  }

  Future<void> _write(String id, ProfileUsage u) =>
      _prefs.setString('$_prefix$id', jsonEncode(u.toJson()));

  @override
  Future<Map<String, ProfileUsage>> all() async {
    final out = <String, ProfileUsage>{};
    for (final k in _prefs.getKeys()) {
      if (!k.startsWith(_prefix)) continue;
      final id = k.substring(_prefix.length);
      final u = _read(id);
      if (u != null) out[id] = u;
    }
    return out;
  }

  @override
  Future<void> recordScan(String id, {required bool passed}) {
    final u = _read(id) ?? const ProfileUsage.none();
    return _write(
      id,
      ProfileUsage(
        successCount: passed ? u.successCount + 1 : u.successCount,
        failStreak: passed ? 0 : u.failStreak + 1,
        replayMatches: u.replayMatches,
        lastUsed: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> recordReplayMatch(String id) {
    final u = _read(id) ?? const ProfileUsage.none();
    return _write(
      id,
      ProfileUsage(
        successCount: u.successCount,
        failStreak: u.failStreak,
        replayMatches: u.replayMatches + 1,
        lastUsed: u.lastUsed,
      ),
    );
  }

  @override
  Future<void> forget(String id) => _prefs.remove('$_prefix$id');
}
