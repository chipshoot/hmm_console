import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/activity.dart';
import 'activity_providers.dart';

/// The most recent activity of the last year, for the Health hub's tile.
final lastActivityProvider = FutureProvider.autoDispose<Activity?>((ref) async {
  final now = DateTime.now();
  final all = await ref
      .watch(activityRepositoryProvider)
      .activitiesBetween(now.subtract(const Duration(days: 365)), now);
  if (all.isEmpty) return null;
  return all.reduce((a, b) => a.start.utc.isAfter(b.start.utc) ? a : b);
});
