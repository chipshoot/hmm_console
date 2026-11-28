import 'dart:math' as math;

import '../../document_type.dart';
import 'fuel_receipt_draft.dart';

final class FuelCheck {
  const FuelCheck({
    required this.result,
    this.acceptedUnitPrice,
    this.usedCents = false,
  });

  final CheckResult result;

  /// The unit price that satisfied the check (divided by 100 when ¢/L fit).
  final double? acceptedUnitPrice;
  final bool usedCents;
}

const _eps = 1e-9;

bool _within(double a, double b, double tol) => (a - b).abs() <= tol + _eps;

/// Pure arithmetic checks on a fuel receipt draft.
FuelCheck fuelChecks(FuelReceiptDraft d) {
  final problems = <String>[
    if (d.volume == null) 'missingVolume',
    if (d.unitPrice == null) 'missingUnitPrice',
    if (d.subtotal == null && d.total == null) 'missingAmount',
  ];
  if (problems.isNotEmpty) {
    return FuelCheck(
      result: CheckResult.failed(problems),
      acceptedUnitPrice: d.unitPrice,
    );
  }

  final volume = d.volume!;
  final price = d.unitPrice!;
  final target = (d.subtotal ?? d.total)!;
  final tol = math.max(0.02, 0.005 * target);

  var accepted = price;
  var usedCents = false;
  var ok = _within(volume * price, target, tol);
  if (!ok && _within(volume * price / 100, target, tol)) {
    ok = true;
    accepted = price / 100;
    usedCents = true;
  }
  if (!ok) problems.add('volumeTimesPrice');

  if (d.discounts.isNotEmpty && d.subtotal != null && d.total != null) {
    final sum = d.discounts.fold<double>(0, (s, x) => s + x.amount);
    if (!_within(d.subtotal! - sum, d.total!, 0.02)) {
      problems.add('discountsDontAddUp');
    }
  }

  return FuelCheck(
    result: problems.isEmpty
        ? const CheckResult.passed()
        : CheckResult.failed(problems),
    acceptedUnitPrice: accepted,
    usedCents: usedCents,
  );
}
