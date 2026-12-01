import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repository_providers.dart';
import '../../notes/data/subsystem_anchor.dart';
import '../../notes/states/attached_notes_state.dart';
import '../domain/health_case.dart';

/// The health cases, newest first. Mutations re-list, and refresh the note
/// lists of the anchor and the case they touch.
class HealthCasesState extends AsyncNotifier<List<HealthCase>> {
  @override
  Future<List<HealthCase>> build() =>
      ref.watch(healthCaseRepositoryModeProvider).listCases();

  Future<int> _anchorId() async =>
      (await ref.read(healthAnchorProvider.future)).id;

  Future<HealthCase> create(String title, DateTime date) async {
    final created = await ref
        .read(healthCaseRepositoryModeProvider)
        .createCase(
          HealthCase(title: title, date: date),
          anchorId: await _anchorId(),
        );
    ref.invalidateSelf();
    return created;
  }

  Future<void> save(HealthCase c) async {
    await ref.read(healthCaseRepositoryModeProvider).updateCase(c);
    ref.invalidate(healthCaseProvider(c.id!));
    ref.invalidateSelf();
  }

  /// Moves the case's notes to Health in general, then deletes the case.
  Future<void> delete(int id) async {
    final anchorId = await _anchorId();
    await ref
        .read(healthCaseRepositoryModeProvider)
        .deleteCase(id, moveNotesTo: anchorId);
    ref.invalidate(attachedNotesProvider(anchorId));
    ref.invalidate(attachedNotesProvider(id));
    ref.invalidateSelf();
  }
}

final healthCasesStateProvider =
    AsyncNotifierProvider<HealthCasesState, List<HealthCase>>(
      HealthCasesState.new,
    );

/// One case by id; null when it is missing or deleted.
final healthCaseProvider = FutureProvider.autoDispose.family<HealthCase?, int>(
  (ref, id) => ref.watch(healthCaseRepositoryModeProvider).getCase(id),
);
