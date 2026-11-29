import '../doc_ai_policy.dart';
import '../document_type.dart';

/// What one reader found on a pink slip (proof-of-insurance card). Dates are
/// local calendar dates.
final class InsuranceCardDraft implements DocDraft {
  const InsuranceCardDraft({
    required this.source,
    this.insurer,
    this.policyNumber,
    this.effectiveDate,
    this.expiryDate,
    this.vin,
    this.vehicleYear,
    this.vehicleMake,
    this.vehicleModel,
    this.namedInsured,
    this.rawText,
  });

  final DraftSource source;
  final String? insurer;
  final String? policyNumber;
  final DateTime? effectiveDate;
  final DateTime? expiryDate;
  final String? vin;
  final String? vehicleYear;
  final String? vehicleMake;
  final String? vehicleModel;

  /// Shown only; never stored on the policy.
  final String? namedInsured;

  @override
  final String? rawText;

  @override
  DraftSource get draftSource => source;

  @override
  bool get isEmpty =>
      effectiveDate == null &&
      expiryDate == null &&
      [
        insurer,
        policyNumber,
        vin,
        vehicleYear,
        vehicleMake,
        vehicleModel,
        namedInsured,
      ].every((v) => v == null || v.trim().isEmpty);
}
