import '../../doc_scan/domain/insurance/insurance_card_draft.dart';

/// The policy form fields a pink slip can fill.
class InsuranceFormValues {
  const InsuranceFormValues({
    this.provider = '',
    this.policyNumber = '',
    this.effective,
    this.expiry,
  });

  final String provider;
  final String policyNumber;
  final DateTime? effective;
  final DateTime? expiry;
}

bool _sameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// Fills the form from [draft]: only empty fields, plus, when renewing,
/// fields that still hold the value [copied] from the old policy. Anything
/// the user typed is kept. [filled] counts the fields that changed.
({InsuranceFormValues values, int filled}) applyInsuranceCard({
  required InsuranceFormValues current,
  InsuranceFormValues? copied,
  required InsuranceCardDraft draft,
}) {
  var filled = 0;

  String text(String cur, String? copiedValue, String? card) {
    final c = card?.trim();
    if (c == null || c.isEmpty) return cur;
    final fillable =
        cur.trim().isEmpty ||
        (copiedValue != null && cur.trim() == copiedValue.trim());
    if (!fillable || cur.trim() == c) return cur;
    filled++;
    return c;
  }

  DateTime? date(DateTime? cur, DateTime? copiedValue, DateTime? card) {
    if (card == null) return cur;
    final fillable =
        cur == null || (copied != null && _sameDay(cur, copiedValue));
    if (!fillable || _sameDay(cur, card)) return cur;
    filled++;
    return card;
  }

  final values = InsuranceFormValues(
    provider: text(current.provider, copied?.provider, draft.insurer),
    policyNumber: text(
      current.policyNumber,
      copied?.policyNumber,
      draft.policyNumber,
    ),
    effective: date(current.effective, copied?.effective, draft.effectiveDate),
    expiry: date(current.expiry, copied?.expiry, draft.expiryDate),
  );
  return (values: values, filled: filled);
}

/// True when the card's VIN and the car's VIN are both full VINs and differ.
bool vinMismatch(String? cardVin, String? carVin) {
  final a = (cardVin ?? '').trim().toUpperCase();
  final b = (carVin ?? '').trim().toUpperCase();
  return a.length == 17 && b.length == 17 && a != b;
}
