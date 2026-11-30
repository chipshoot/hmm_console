import '../../doc_scan/domain/ids/health_card_type.dart';
import 'health_card.dart';

/// Fills [current] from a scan.
///
/// - Adding or editing ([renew] false): only empty fields are filled.
/// - Renewing: read values replace the old card's number, version code,
///   issued and expiry dates. A field the scan didn't read keeps its old
///   value and is listed in `notRead`, so the screen can mark it. Values
///   are never cleared, so the expiry reminder is never lost.
///
/// `filled` counts the fields that changed. Province is filled only when
/// empty, in both modes.
({HealthCard card, Set<String> notRead, int filled}) applyHealthCardScan({
  required HealthCard current,
  required HealthCardDraft draft,
  required bool renew,
}) {
  var card = current;
  var filled = 0;
  final notRead = <String>{};

  bool blank(String? v) => v == null || v.trim().isEmpty;

  void text(
    String name,
    String? now,
    String? read,
    HealthCard Function(String v) set,
  ) {
    if (read == null || read.trim().isEmpty) {
      if (renew) notRead.add(name);
      return;
    }
    if (!renew && !blank(now)) return;
    if (now == read) return;
    card = set(read);
    filled++;
  }

  void date(
    String name,
    DateTime? now,
    DateTime? read,
    HealthCard Function(DateTime v) set,
  ) {
    if (read == null) {
      if (renew) notRead.add(name);
      return;
    }
    if (!renew && now != null) return;
    if (now == read) return;
    card = set(read);
    filled++;
  }

  text('number', current.number, draft.number, (v) => card.copyWith(number: v));
  text(
    'versionCode',
    current.versionCode,
    draft.versionCode,
    (v) => card.copyWith(versionCode: v),
  );
  date(
    'issuedDate',
    current.issuedDate,
    draft.issuedDate,
    (v) => card.copyWith(issuedDate: v),
  );
  date(
    'expiryDate',
    current.expiryDate,
    draft.expiryDate,
    (v) => card.copyWith(expiryDate: v),
  );
  if (blank(current.province) && !blank(draft.province)) {
    card = card.copyWith(province: draft.province);
    filled++;
  }
  return (card: card, notRead: notRead, filled: filled);
}
