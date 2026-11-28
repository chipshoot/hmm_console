import '../../../../gas_log/domain/entities/gas_station.dart';
import '../../../../gas_log/domain/services/unit_converter.dart';
import '../../../../settings/domain/gas_log_units.dart';
import '../../profiles/scan_profile.dart';
import 'fuel_receipt_draft.dart';

/// What the fuel form holds; [touched] marks fields the user edited.
final class FuelFormValues {
  const FuelFormValues({
    required this.date,
    required this.grade,
    required this.touched,
    required this.isNew,
    this.fuel,
    this.unitPrice,
    this.totalPrice,
    this.receiptNumber,
    this.comment,
    this.station,
  });

  final DateTime date;
  final double? fuel;
  final double? unitPrice;
  final double? totalPrice;
  final String grade;
  final String? receiptNumber;
  final String? comment;
  final GasStation? station;
  final Set<FuelField> touched;
  final bool isNew;

  FuelFormValues copyWith({
    DateTime? date,
    double? fuel,
    double? unitPrice,
    double? totalPrice,
    String? grade,
    String? receiptNumber,
    String? comment,
    GasStation? station,
    Set<FuelField>? touched,
    bool? isNew,
  }) => FuelFormValues(
    date: date ?? this.date,
    fuel: fuel ?? this.fuel,
    unitPrice: unitPrice ?? this.unitPrice,
    totalPrice: totalPrice ?? this.totalPrice,
    grade: grade ?? this.grade,
    receiptNumber: receiptNumber ?? this.receiptNumber,
    comment: comment ?? this.comment,
    station: station ?? this.station,
    touched: touched ?? this.touched,
    isNew: isNew ?? this.isNew,
  );
}

final class FuelApplyContext {
  const FuelApplyContext({
    required this.fuelUnit,
    required this.currency,
    required this.stations,
    required this.gradeOptions,
    this.profile,
    this.now,
  });

  final FuelUnit fuelUnit;
  final CurrencyCode currency;
  final List<GasStation> stations;
  final List<String> gradeOptions;
  final ScanProfile? profile;

  /// The current time (defaults to the clock); bounds the scanned date.
  final DateTime? now;
}

/// The date picker's range starts here and ends today.
final _firstPickerDate = DateTime(2000);

final class FuelApplyResult {
  const FuelApplyResult({
    required this.values,
    required this.filledCount,
    required this.totalSetManually,
    required this.currencyMismatch,
    this.unmatchedStationName,
    this.discountLine,
  });

  final FuelFormValues values;
  final int filledCount;

  /// Stops the fuel x price auto-calculation.
  final bool totalSetManually;
  final String? unmatchedStationName;
  final String? discountLine;
  final bool currencyMismatch;
}

bool _blank(String? s) => s == null || s.trim().isEmpty;

/// Pure. Fills only empty fields; on a new log untouched defaults (date,
/// 'Regular' grade, auto total) count as empty. Currency is never converted
/// and a station is only ever picked from [FuelApplyContext.stations].
FuelApplyResult applyFuelDraft(
  FuelFormValues form,
  FuelReceiptDraft draft,
  FuelApplyContext ctx,
) {
  bool untouchedNew(FuelField f) => form.isNew && !form.touched.contains(f);

  var date = form.date;
  var fuel = form.fuel;
  var unitPrice = form.unitPrice;
  var total = form.totalPrice;
  var grade = form.grade;
  var receiptNumber = form.receiptNumber;
  var comment = form.comment;
  var station = form.station;
  var filled = 0;
  var totalSetManually = false;
  String? unmatched;
  String? discountLine;

  // A misread date outside the picker's range (2000..today) is skipped.
  final now = ctx.now ?? DateTime.now();
  final endOfToday = DateTime(now.year, now.month, now.day + 1);
  final scannedDate = draft.date;
  final dateInRange =
      scannedDate != null &&
      !scannedDate.isBefore(_firstPickerDate) &&
      scannedDate.isBefore(endOfToday);
  if (dateInRange && untouchedNew(FuelField.date)) {
    date = scannedDate;
    filled++;
  }

  final formApi = ctx.fuelUnit.apiValue;
  final receiptApi = switch (draft.volumeUnit) {
    VolumeUnit.litre => FuelUnit.liter.apiValue,
    VolumeUnit.gallon => FuelUnit.gallon.apiValue,
    null => formApi,
  };

  if (draft.volume != null && fuel == null) {
    fuel = UnitConverter.convertVolume(draft.volume!, receiptApi, formApi);
    filled++;
  }
  if (draft.unitPrice != null && unitPrice == null) {
    unitPrice =
        draft.unitPrice! * UnitConverter.convertVolume(1, formApi, receiptApi);
    filled++;
  }

  final paid = draft.total ?? draft.subtotal;
  if (paid != null && (total == null || untouchedNew(FuelField.total))) {
    total = paid;
    totalSetManually = true;
    filled++;
  }

  final printedGrade = draft.grade?.trim();
  if (printedGrade != null &&
      printedGrade.isNotEmpty &&
      (_blank(grade) ||
          (grade == 'Regular' && untouchedNew(FuelField.grade)))) {
    final lower = printedGrade.toLowerCase();
    String? mapped;
    for (final e
        in (ctx.profile?.gradeMap ?? const <String, String>{}).entries) {
      if (e.key.toLowerCase() == lower) mapped = e.value;
    }
    if (mapped == null) {
      for (final o in ctx.gradeOptions) {
        if (o.toLowerCase() == lower) mapped = o;
      }
    }
    if (mapped != null) {
      grade = mapped;
      filled++;
    }
  }

  if (!_blank(draft.receiptNumber) && _blank(receiptNumber)) {
    receiptNumber = draft.receiptNumber!.trim();
    filled++;
  }

  if (station == null) {
    GasStation? match;
    final pid = ctx.profile?.stationId;
    if (pid != null) {
      for (final s in ctx.stations) {
        if (s.id?.toString() == pid) match = s;
      }
    }
    final printed = draft.stationName?.trim().toLowerCase();
    if (match == null && printed != null && printed.isNotEmpty) {
      for (final s in ctx.stations) {
        final n = s.name.trim().toLowerCase();
        if (n.isEmpty) continue;
        if (n.contains(printed) || printed.contains(n)) {
          match = s;
          break;
        }
      }
    }
    if (match != null) {
      station = match;
      filled++;
    } else if (!_blank(draft.stationName)) {
      unmatched = draft.stationName;
    }
  }

  if (draft.discounts.isNotEmpty) {
    discountLine =
        'Discounts: ${draft.discounts.map((d) => '${d.label} −${d.amount.toStringAsFixed(2)}').join(', ')}';
    comment = _blank(comment) ? discountLine : '$comment\n$discountLine';
    filled++;
  }

  final cur = draft.currency;
  return FuelApplyResult(
    values: FuelFormValues(
      date: date,
      fuel: fuel,
      unitPrice: unitPrice,
      totalPrice: total,
      grade: grade,
      receiptNumber: receiptNumber,
      comment: comment,
      station: station,
      touched: form.touched,
      isNew: form.isNew,
    ),
    filledCount: filled,
    totalSetManually: totalSetManually,
    unmatchedStationName: unmatched,
    discountLine: discountLine,
    currencyMismatch: cur != null && cur.toUpperCase() != ctx.currency.apiValue,
  );
}
