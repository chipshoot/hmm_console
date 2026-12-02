import '../../../core/util/uuid.dart';
import '../../activity/domain/offset_date_time.dart';
import '../contract/i_glucose_repository.dart';
import '../domain/glucose_reading.dart';
import '../domain/glucose_units.dart';
import '../states/glucose_settings_providers.dart';
import 'glucose_sample_source.dart';

/// Fixed namespace for imported reading ids. Never change it: ids must stay
/// the same across reinstalls and devices so a sample is imported once.
const kGlucoseIdNamespace = '5b6f2c1e-8d3a-4f7b-9e2c-1a4d6b8c0e57';

/// The reading id for a health store sample: UUID v5 over
/// `appleHealth:<sampleId>`.
String glucoseIdForSample(String sampleId) =>
    uuidV5(kGlucoseIdNamespace, 'appleHealth:$sampleId');

/// The sync lock was held (a sync or another exclusive run), so the import
/// stopped. Nothing past the readings already saved changed; the next run
/// catches up.
class GlucoseImportBusy implements Exception {
  const GlucoseImportBusy();

  @override
  String toString() => 'GlucoseImportBusy';
}

class GlucoseImportResult {
  const GlucoseImportResult({this.added = 0, this.seen = 0, this.error});

  /// Readings created by this run.
  final int added;

  /// Distinct samples the source returned.
  final int seen;

  /// Set when the run failed; the window end and first-import flag were not
  /// advanced. They are also left alone by a first run that saw nothing.
  final Object? error;
}

OffsetDateTime _deviceOffset(DateTime utc) =>
    OffsetDateTime.fromLocal(utc.toLocal());

/// Copies new health store samples into the glucose log. A sample whose
/// reading exists, live or deleted, is skipped, and so is one that a reading
/// typed into Hmm already records (same value within [matchWindow]); existing
/// readings are never modified.
class GlucoseImporter {
  GlucoseImporter({
    required this.repo,
    required this.source,
    required this.prefs,
    required this.now,
    required this.runExclusive,
    this.toOffset = _deviceOffset,
  });

  static const chunkSize = 100;

  /// How far before the last run each run looks again, so readings that
  /// reach the health store late (a meter app synced days later) are caught.
  static const overlap = Duration(days: 30);

  /// A typed reading this close in time, with [matchMgdl] the same value,
  /// is taken to be the same test as a health store sample.
  static const matchWindow = Duration(minutes: 5);

  /// mg/dL difference still counted as the same value: covers a value typed
  /// in mmol/L to one decimal (±0.05 mmol/L ≈ ±0.9 mg/dL).
  static const matchMgdl = 1.0;

  final IGlucoseRepository repo;
  final GlucoseSampleSource source;
  final GlucoseImportPrefs prefs;
  final DateTime Function() now;

  /// Returns null without running the body when the sync lock is held.
  final Future<T?> Function<T>(Future<T> Function() body) runExclusive;

  /// The recorded time for a sample instant: the zone's offset at that
  /// instant, by default the device's.
  final OffsetDateTime Function(DateTime utc) toOffset;

  /// Imports once. [manual] runs ask for access before the first import.
  Future<GlucoseImportResult> run({required bool manual}) async {
    var added = 0;
    var seen = 0;
    // Typed readings already standing in for a sample this run.
    final matched = <String>{};
    try {
      final importedOnce = await prefs.importedOnce();
      // iOS hides a refusal: a denied request simply yields no samples.
      if (manual && !importedOnce) await source.requestAccess();

      final end = now().toUtc();
      final lastEnd = await prefs.lastImportEnd();
      final from = lastEnd == null
          ? DateTime.utc(2000)
          : lastEnd.subtract(overlap);

      final bySampleId = <String, GlucoseSample>{};
      for (final s in await source.samples(from, end)) {
        bySampleId.putIfAbsent(s.sampleId, () => s);
      }
      final samples = bySampleId.values.toList();
      seen = samples.length;

      for (var i = 0; i < samples.length; i += chunkSize) {
        final chunk = samples.sublist(
          i,
          i + chunkSize < samples.length ? i + chunkSize : samples.length,
        );
        // The existence check and the save share the lock, so a sync cannot
        // land the same note in between and be overwritten.
        final saved = await runExclusive<int>(() => _saveNew(chunk, matched));
        if (saved == null) throw const GlucoseImportBusy();
        added += saved;
      }

      // An empty first run (often access not granted yet, which iOS shows
      // as no samples) advances nothing: the next run reads all history and
      // asks for access again instead of only the last 30 days.
      if (lastEnd == null && seen == 0) {
        return const GlucoseImportResult();
      }
      await prefs.setLastImportEnd(end);
      await prefs.markImportedOnce();
      return GlucoseImportResult(added: added, seen: seen);
    } catch (e) {
      return GlucoseImportResult(added: added, seen: seen, error: e);
    }
  }

  /// Saves the chunk's new samples as one batch, so the glucose log reloads
  /// once per chunk rather than once per reading.
  Future<int> _saveNew(List<GlucoseSample> chunk, Set<String> matched) async {
    final typed = await _typedNear(chunk);
    final fresh = <GlucoseReading>[];
    for (final s in chunk) {
      final id = glucoseIdForSample(s.sampleId);
      if (await repo.existsIncludingDeleted(id)) continue;
      final twin = _twin(s, typed, matched);
      if (twin != null) {
        matched.add(twin.id);
        continue;
      }
      fresh.add(
        GlucoseReading(
          id: id,
          takenAt: toOffset(s.instantUtc.toUtc()),
          glucose: GlucoseValue(s.mgdl, GlucoseUnit.mgdl),
          source: GlucoseSource.appleHealth,
          appleHealth: AppleHealthRef(
            sampleId: s.sampleId,
            sourceName: s.sourceName,
          ),
        ),
      );
    }
    await repo.saveReadings(fresh);
    return fresh.length;
  }

  /// Live readings not imported from the health store, around the chunk.
  Future<List<GlucoseReading>> _typedNear(List<GlucoseSample> chunk) async {
    if (chunk.isEmpty) return const [];
    var first = chunk.first.instantUtc.toUtc();
    var last = first;
    for (final s in chunk) {
      final t = s.instantUtc.toUtc();
      if (t.isBefore(first)) first = t;
      if (t.isAfter(last)) last = t;
    }
    final near = await repo.readingsBetween(
      first.subtract(matchWindow),
      last.add(matchWindow).add(const Duration(seconds: 1)),
    );
    return [
      for (final r in near)
        if (r.source != GlucoseSource.appleHealth) r,
    ];
  }

  /// The closest unmatched typed reading that records the same test as [s].
  GlucoseReading? _twin(
    GlucoseSample s,
    List<GlucoseReading> typed,
    Set<String> matched,
  ) {
    final at = s.instantUtc.toUtc();
    GlucoseReading? best;
    Duration? bestGap;
    for (final r in typed) {
      if (matched.contains(r.id)) continue;
      final gap = r.takenAt.utc.difference(at).abs();
      if (gap > matchWindow) continue;
      final diff = (r.glucose.inUnit(GlucoseUnit.mgdl) - s.mgdl).abs();
      if (diff > matchMgdl) continue;
      if (bestGap == null || gap < bestGap) {
        best = r;
        bestGap = gap;
      }
    }
    return best;
  }
}
