import '../domain/health_case.dart';

/// Health cases ("Annual exam 2026"), each one note that health notes attach
/// to. Local/cloudStorage only, like the health card.
abstract interface class IHealthCaseRepository {
  /// Newest date first; cases with no date last; ties by newest id.
  Future<List<HealthCase>> listCases();

  /// Null when [id] is missing, deleted, or not a case.
  Future<HealthCase?> getCase(int id);

  /// Creates the case note attached to the Health anchor [anchorId].
  Future<HealthCase> createCase(HealthCase c, {required int anchorId});

  Future<HealthCase> updateCase(HealthCase c);

  /// Moves every note attached to the case to [moveNotesTo] (the Health
  /// anchor) first, then deletes the case. Notes are never deleted with it.
  Future<void> deleteCase(int id, {required int moveNotesTo});
}

/// Thrown by the repository provider in Cloud API mode, which has no case
/// storage.
class HealthCasesCloudApiUnavailable implements Exception {
  const HealthCasesCloudApiUnavailable();
  @override
  String toString() => 'Health cases are not available in Cloud API mode';
}
