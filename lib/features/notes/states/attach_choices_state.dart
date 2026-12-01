import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../health/states/health_cases_state.dart';
import '../data/subsystem_anchor.dart';

/// One thing a note can be attached to from the editor's strip: a subsystem
/// anchor ([anchorSubject] set) or a health case ([caseTitle] set). The strip
/// turns these into localized labels.
typedef AttachChoice = ({int id, String? anchorSubject, String? caseTitle});

/// The anchors, then the health cases newest first. Cases that can't load
/// (e.g. Cloud API mode) are left out, so the anchors are always offered.
final attachChoicesProvider = FutureProvider<List<AttachChoice>>((ref) async {
  final anchors = await ref.watch(subsystemAnchorsProvider.future);
  var cases = const <({int id, String title})>[];
  try {
    final list = await ref.watch(healthCasesStateProvider.future);
    cases = [
      for (final c in list)
        if (c.id != null) (id: c.id!, title: c.title),
    ];
  } catch (_) {
    // Cases unavailable: anchors only.
  }
  return [
    for (final a in anchors)
      (id: a.id, anchorSubject: a.subject, caseTitle: null),
    for (final c in cases) (id: c.id, anchorSubject: null, caseTitle: c.title),
  ];
});
