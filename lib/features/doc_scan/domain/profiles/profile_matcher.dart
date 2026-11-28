import '../ocr_text.dart';
import 'scan_profile.dart';

final class ProfileMatcher {
  /// The profile with the most distinct keywords found; ties go to the latest
  /// `lastUsed` (null is oldest), then to list order. Null when none match.
  ScanProfile? match(
    OcrText text,
    List<ScanProfile> profiles,
    Map<String, ProfileUsage> usage,
  ) {
    final hay = text.normalized;
    ScanProfile? best;
    var bestScore = 0;
    DateTime? bestUsed;
    for (final p in profiles) {
      final keys = {
        for (final k in p.matchKeywords)
          if (k.trim().isNotEmpty)
            k.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase(),
      };
      final score = keys.where(hay.contains).length;
      if (score == 0) continue;
      final used = usage[p.id]?.lastUsed;
      final better =
          score > bestScore ||
          (score == bestScore &&
              used != null &&
              (bestUsed == null || used.isAfter(bestUsed)));
      if (better) {
        best = p;
        bestScore = score;
        bestUsed = used;
      }
    }
    return best;
  }
}
