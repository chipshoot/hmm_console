import '../../../core/data/attachments/attachment_ref.dart';
import 'entities/auto_insurance_policy.dart';

/// A renewal is offered this long after a policy expired: the same grace
/// window the calendar keeps a lapsed policy visible.
const kRenewGraceDays = 90;

DateTime _day(DateTime v) {
  final l = v.toLocal();
  return DateTime(l.year, l.month, l.day);
}

bool _sameDay(DateTime? a, DateTime? b) =>
    a != null && b != null && _day(a) == _day(b);

DateTime _addMonths(DateTime d, int months) {
  final total = d.month - 1 + months;
  final y = d.year + total ~/ 12;
  final m = total % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d.day > lastDay ? lastDay : d.day);
}

/// The expiry of the term after [oldEffective]–[oldExpiry], keeping its
/// length: whole months when both dates fall on the same day of the month,
/// otherwise days. Local midnight, stored as UTC like the form's pickers.
DateTime renewedExpiry(DateTime oldEffective, DateTime oldExpiry) {
  final from = _day(oldEffective);
  final to = _day(oldExpiry);
  final DateTime next;
  if (from.day == to.day) {
    final months = (to.year - from.year) * 12 + to.month - from.month;
    next = _addMonths(to, months);
  } else {
    // Whole days between the local dates, rounded so a DST change in
    // between can't lose one; then calendar arithmetic, not a Duration.
    final days = (to.difference(from).inHours / 24).round();
    next = DateTime(to.year, to.month, to.day + days);
  }
  return next.toUtc();
}

/// A new policy for the term after [old]: copied details, the next dates,
/// no notes or attachments.
AutoInsurancePolicy renewalDraft(
  AutoInsurancePolicy old, {
  PolicyRenewal? renewal,
}) => AutoInsurancePolicy(
  id: 0,
  automobileId: old.automobileId,
  provider: old.provider,
  policyNumber: old.policyNumber,
  effectiveDate: old.expiryDate,
  expiryDate: renewedExpiry(old.effectiveDate, old.expiryDate),
  premium: old.premium,
  currency: old.currency,
  deductible: old.deductible,
  coverage: old.coverage,
  isActive: true,
  contacts: old.contacts,
  attachments: NoteAttachments.empty,
  renewal: renewal,
);

/// Note uuids of every policy some newer term renewed.
Set<String> renewedUuids(Iterable<AutoInsurancePolicy> ps) => {
  for (final p in ps)
    if (p.renewal != null) p.renewal!.fromUuid,
};

/// Renew is offered for a policy no term has renewed yet, until
/// [kRenewGraceDays] after it expired, whether or not it is switched on.
bool canRenew(AutoInsurancePolicy p, Set<String> renewed, DateTime now) {
  final uuid = p.noteUuid;
  if (uuid != null && renewed.contains(uuid)) return false;
  final today = _day(now);
  final cutoff = DateTime(today.year, today.month, today.day - kRenewGraceDays);
  return !_day(p.expiryDate).isBefore(cutoff);
}

/// One chain of terms: the newest and the ones it renewed, newest first.
class PolicyTerms {
  const PolicyTerms(this.current, this.previous);
  final AutoInsurancePolicy current;
  final List<AutoInsurancePolicy> previous;
}

/// Groups [ps] into renewal chains, newest chain first.
List<PolicyTerms> groupTerms(List<AutoInsurancePolicy> ps) {
  final byUuid = {
    for (final p in ps)
      if (p.noteUuid != null) p.noteUuid!: p,
  };
  final renewed = renewedUuids(ps);
  final placed = <AutoInsurancePolicy>{};
  final out = <PolicyTerms>[];

  List<AutoInsurancePolicy> back(AutoInsurancePolicy head) {
    final prev = <AutoInsurancePolicy>[];
    var at = head;
    while (true) {
      final from = at.renewal?.fromUuid;
      final p = from == null ? null : byUuid[from];
      if (p == null || placed.contains(p)) break;
      placed.add(p);
      prev.add(p);
      at = p;
    }
    return prev;
  }

  for (final h in ps) {
    if (h.noteUuid != null && renewed.contains(h.noteUuid)) continue;
    placed.add(h);
    out.add(PolicyTerms(h, back(h)));
  }
  // Anything left sits in a cycle with no head: newest first, each once.
  final rest = ps.where((p) => !placed.contains(p)).toList()
    ..sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
  for (final p in rest) {
    if (placed.contains(p)) continue;
    placed.add(p);
    out.add(PolicyTerms(p, back(p)));
  }
  out.sort(
    (a, b) => b.current.effectiveDate.compareTo(a.current.effectiveDate),
  );
  return out;
}

/// What a renewal changes on the car's own insurance fields: each follows
/// the new term only when it was empty or matched the old policy. Null when
/// neither changes.
({String? policyNumber, DateTime? expiry})? carInsuranceUpdate({
  String? carNumber,
  DateTime? carExpiry,
  required AutoInsurancePolicy old,
  required AutoInsurancePolicy next,
}) {
  final n = (carNumber ?? '').trim();
  final number =
      (n.isEmpty || n == old.policyNumber.trim()) &&
          n != next.policyNumber.trim()
      ? next.policyNumber
      : null;
  final expiry =
      (carExpiry == null || _sameDay(carExpiry, old.expiryDate)) &&
          !_sameDay(carExpiry, next.expiryDate)
      ? next.expiryDate
      : null;
  if (number == null && expiry == null) return null;
  return (policyNumber: number, expiry: expiry);
}
