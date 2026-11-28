import 'scan_profile.dart';

/// Synced store profiles (SyncableSettings `docScan.profiles`).
abstract interface class ScanProfileRepository {
  Future<List<ScanProfile>> forDocType(String docType);
  Stream<List<ScanProfile>> watch(String docType);

  /// Replaces by id, enforces the 50 cap (least recently used goes).
  Future<void> upsert(ScanProfile profile);
  Future<void> delete(String id);
}

/// Per-device counters; never synced.
abstract interface class ProfileUsageStore {
  Future<Map<String, ProfileUsage>> all();
  Future<void> recordScan(String id, {required bool passed});
  Future<void> recordReplayMatch(String id);
  Future<void> forget(String id);
}
