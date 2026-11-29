import '../document_type.dart';
import 'insurance_card_draft.dart';

bool _has(String? v) => v != null && v.trim().isNotEmpty;

/// A usable pink slip read gives the policy number and the expiry date.
CheckResult insuranceCardCheck(InsuranceCardDraft d) {
  final problems = [
    if (!_has(d.policyNumber)) 'noPolicyNumber',
    if (d.expiryDate == null) 'noExpiryDate',
  ];
  return problems.isEmpty
      ? const CheckResult.passed()
      : CheckResult.failed(problems);
}

String? _pick(String? a, String? b) => _has(a) ? a : (_has(b) ? b : null);

/// Field by field, [primary] first.
InsuranceCardDraft mergeInsuranceCards(
  InsuranceCardDraft primary,
  InsuranceCardDraft fallback,
) => InsuranceCardDraft(
  source: primary.source,
  insurer: _pick(primary.insurer, fallback.insurer),
  policyNumber: _pick(primary.policyNumber, fallback.policyNumber),
  effectiveDate: primary.effectiveDate ?? fallback.effectiveDate,
  expiryDate: primary.expiryDate ?? fallback.expiryDate,
  vin: _pick(primary.vin, fallback.vin),
  vehicleYear: _pick(primary.vehicleYear, fallback.vehicleYear),
  vehicleMake: _pick(primary.vehicleMake, fallback.vehicleMake),
  vehicleModel: _pick(primary.vehicleModel, fallback.vehicleModel),
  namedInsured: _pick(primary.namedInsured, fallback.namedInsured),
  rawText: primary.rawText ?? fallback.rawText,
);
