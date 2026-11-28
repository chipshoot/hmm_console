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

  final Map<FuelField, Object?> values;
  final String? stationId;

  /// Empty when no grade was saved.
  final String grade;
}
