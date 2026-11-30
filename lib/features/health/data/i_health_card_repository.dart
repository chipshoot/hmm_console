import '../domain/health_card.dart';

/// The single health card. Local/cloudStorage only, like the driver's
/// licence.
abstract interface class IHealthCardRepository {
  Future<HealthCard?> getCard();

  /// Creates the card note or updates the existing one. Never creates a
  /// second.
  Future<HealthCard> saveCard(HealthCard card);

  /// The note backing the card, or null before the first save. Vault paths
  /// are keyed by note id, so photos can only be stored once it exists.
  Future<int?> noteId();
  Future<String?> noteUuid();
}

/// Thrown by the repository provider in Cloud API mode, which has no health
/// card storage.
class HealthCardCloudApiUnavailable implements Exception {
  const HealthCardCloudApiUnavailable();
  @override
  String toString() => 'The health card is not available in Cloud API mode';
}
