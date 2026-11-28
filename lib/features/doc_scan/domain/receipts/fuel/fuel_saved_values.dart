import '../../../../gas_log/domain/services/unit_converter.dart';
import '../../../../settings/domain/gas_log_units.dart';
import 'apply_fuel_draft.dart';
import 'fuel_receipt_draft.dart';

/// What the owner saved for a fuel receipt, in the receipt's own units:
/// volume as printed (L or gal), unit price per that unit in currency (not
/// cents), money as `double`, date as `DateTime`, text and receipt number as
/// `String`.
final class FuelSavedValues {
  const FuelSavedValues({
    required this.values,
    this.stationId,
    this.grade = '',
  });

  /// Converts the form's fuel and unit price back to the receipt's units;
  /// money is taken as entered.
  factory FuelSavedValues.fromForm(
    FuelFormValues v, {
    required VolumeUnit receiptUnit,
    required FuelUnit formUnit,
  }) {
    final receiptApi = receiptUnit == VolumeUnit.litre
        ? FuelUnit.liter.apiValue
        : FuelUnit.gallon.apiValue;
    final formApi = formUnit.apiValue;
    final fuel = v.fuel;
    final price = v.unitPrice;
    return FuelSavedValues(
      values: {
        FuelField.date: v.date,
        FuelField.volume: fuel == null
            ? null
            : UnitConverter.convertVolume(fuel, formApi, receiptApi),
        FuelField.unitPrice: price == null
            ? null
            : price * UnitConverter.convertVolume(1, receiptApi, formApi),
        FuelField.total: v.totalPrice,
        FuelField.receiptNumber: (v.receiptNumber?.trim().isEmpty ?? true)
            ? null
            : v.receiptNumber!.trim(),
      },
      stationId: v.station?.id?.toString(),
      grade: v.grade,
    );
  }

  final Map<FuelField, Object?> values;
  final String? stationId;

  /// Empty when no grade was saved.
  final String grade;
}
