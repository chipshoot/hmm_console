import '../../doc_scan/domain/ids/driver_licence_type.dart';
import 'driver_licence.dart';

/// Same number however it was typed: no spaces or dashes, upper case.
String _normal(String v) => v.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

/// Fills [current] from a licence scan, by the health card's rules:
///
/// - Adding or editing ([renew] false): only empty fields are filled.
/// - Renewing: read values replace the number, class, issued and expiry
///   dates. A field the scan didn't read keeps its old value and is listed
///   in `notRead`. Values are never cleared, so the reminder is never lost.
///
/// `filled` counts the fields that changed. A number equal once spaces,
/// dashes and case are ignored is left as it is. Province is filled only
/// when empty, in both modes.
({DriverLicence licence, Set<String> notRead, int filled}) applyLicenceScan({
  required DriverLicence current,
  required LicenceDraft draft,
  required bool renew,
}) {
  var licence = current;
  var filled = 0;
  final notRead = <String>{};

  bool blank(String? v) => v == null || v.trim().isEmpty;

  void text(
    String name,
    String? now,
    String? read,
    DriverLicence Function(String v) set, {
    bool Function(String a, String b)? same,
  }) {
    if (blank(read)) {
      if (renew) notRead.add(name);
      return;
    }
    if (!renew && !blank(now)) return;
    if (now != null && (same?.call(now, read!) ?? now == read)) return;
    licence = set(read!);
    filled++;
  }

  void date(
    String name,
    DateTime? now,
    DateTime? read,
    DriverLicence Function(DateTime v) set,
  ) {
    if (read == null) {
      if (renew) notRead.add(name);
      return;
    }
    if (!renew && now != null) return;
    if (now == read) return;
    licence = set(read);
    filled++;
  }

  text(
    'number',
    current.number,
    draft.number,
    (v) => licence.copyWith(number: v),
    same: (a, b) => _normal(a) == _normal(b),
  );
  text(
    'licenceClass',
    current.licenceClass,
    draft.licenceClass,
    (v) => licence.copyWith(licenceClass: v),
  );
  date(
    'issuedDate',
    current.issuedDate,
    draft.issuedDate,
    (v) => licence.copyWith(issuedDate: v),
  );
  date(
    'expiryDate',
    current.expiryDate,
    draft.expiryDate,
    (v) => licence.copyWith(expiryDate: v),
  );
  if (blank(current.jurisdiction) && !blank(draft.jurisdiction)) {
    licence = licence.copyWith(jurisdiction: draft.jurisdiction);
    filled++;
  }
  return (licence: licence, notRead: notRead, filled: filled);
}
