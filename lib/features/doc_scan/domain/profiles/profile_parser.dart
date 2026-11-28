import '../doc_ai_policy.dart';
import '../ocr_text.dart';
import '../receipts/fuel/fuel_receipt_draft.dart';
import 'scan_profile.dart';
import 'value_extractors.dart';

/// Applies a [ScanProfile] to recognised text through the fixed extractors.
final class ProfileParser {
  /// Null when no rule produced a value.
  FuelReceiptDraft? parse(OcrText text, ScanProfile profile) {
    final lines = text.lines;
    final v = <FuelField, Object>{};
    String? volumeLine;
    for (final e in profile.fields.entries) {
      final r = _apply(lines, e.value);
      if (r == null || !_fits(e.key, r.value)) continue;
      v[e.key] = r.value;
      if (e.key == FuelField.volume) volumeLine = r.line;
    }
    final discounts = <FuelDiscount>[];
    for (final line in lines) {
      final up = line.toUpperCase();
      for (final label in profile.discountLabels) {
        if (label.isEmpty || !up.contains(label.toUpperCase())) continue;
        final m = ValueExtractors.extract(ValueType.money, line);
        if (m is double) discounts.add(FuelDiscount(label, m.abs()));
        break;
      }
    }
    if (v.isEmpty && discounts.isEmpty) return null;

    var price = v[FuelField.unitPrice] as double?;
    if (price != null && profile.priceInCents) price = price / 100;
    var grade = v[FuelField.grade] as String?;
    if (grade != null) {
      final g = grade.trim().toUpperCase();
      for (final e in profile.gradeMap.entries) {
        if (e.key.trim().toUpperCase() == g) {
          grade = e.value;
          break;
        }
      }
    }
    VolumeUnit? unit;
    if (volumeLine != null) {
      final up = volumeLine.toUpperCase();
      unit = RegExp(r'GAL|\d\s*G\s*$').hasMatch(up)
          ? VolumeUnit.gallon
          : VolumeUnit.litre;
    }
    return FuelReceiptDraft(
      source: DraftSource.profile,
      stationName: v[FuelField.stationName] as String?,
      stationAddress: v[FuelField.stationAddress] as String?,
      grade: grade,
      receiptNumber: v[FuelField.receiptNumber] as String?,
      currency: profile.currency,
      rawText: lines.join('\n'),
      date: v[FuelField.date] as DateTime?,
      volume: v[FuelField.volume] as double?,
      unitPrice: price,
      subtotal: v[FuelField.subtotal] as double?,
      total: v[FuelField.total] as double?,
      volumeUnit: unit,
      discounts: discounts,
      profileId: profile.id,
    );
  }

  bool _fits(FuelField f, Object value) => switch (f) {
    FuelField.date => value is DateTime,
    FuelField.volume ||
    FuelField.unitPrice ||
    FuelField.subtotal ||
    FuelField.total => value is double,
    _ => value is String,
  };

  ({Object value, String line})? _apply(List<String> lines, FieldRule rule) {
    for (var i = 0; i < lines.length; i++) {
      final up = lines[i].toUpperCase();
      String? hit;
      for (final l in rule.labels) {
        if (l.isNotEmpty && up.contains(l.toUpperCase())) {
          hit = l;
          break;
        }
      }
      if (hit == null) continue;
      if (rule.position == RulePosition.sameLine) {
        final line = lines[i];
        final at = up.indexOf(hit.toUpperCase());
        final after = line.substring((at + hit.length).clamp(0, line.length));
        var value = ValueExtractors.extract(rule.valueType, after);
        value ??= ValueExtractors.extract(rule.valueType, line, label: hit);
        if (value != null) return (value: value, line: line);
      }
      if (i + 1 < lines.length) {
        final value = ValueExtractors.extract(rule.valueType, lines[i + 1]);
        if (value != null) return (value: value, line: lines[i + 1]);
      }
      return null;
    }
    return null;
  }
}
