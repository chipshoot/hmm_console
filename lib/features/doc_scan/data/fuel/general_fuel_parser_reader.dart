import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/profiles/value_extractors.dart';
import '../../domain/profiles/scan_profile.dart';
import '../../domain/read_context.dart';
import '../../domain/receipts/fuel/fuel_receipt_draft.dart';
import '../../domain/scan_input.dart';
import 'profile_fuel_reader.dart';

/// Profile-free heuristics over recognised fuel receipt text.
class GeneralFuelParserReader implements DocReader<FuelReceiptDraft> {
  GeneralFuelParserReader();

  static final _volumeMarker = RegExp(
    r'(?<![A-Z])(L|LITRES?|LTR|GAL[A-Z]*)(?![A-Z])',
  );
  static final _priceLine = RegExp(r'/L|¢|PRICE');
  static final _centsPrice = RegExp(
    r'(?<![\d.,])(\d+\.\d)(?!\d)\s*(?:¢|C/L)',
    caseSensitive: false,
  );
  static final _grade = RegExp(
    r'\b(REGULAR|REG|PLUS|MID|PREMIUM|SUPREME|DIESEL)\b',
    caseSensitive: false,
  );
  static final _discountLine = RegExp(r'DISCOUNT|SAVINGS|REWARD');
  static final _numberLine = RegExp(r'INVOICE|RECEIPT|AUTH|TRANS');

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<FuelReceiptDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null) return null;
    final lines = text.lines;
    final upper = [for (final l in lines) l.toUpperCase()];

    String? stationName;
    DateTime? date;
    for (var i = 0; i < lines.length; i++) {
      if (stationName == null && !lines[i].contains(RegExp(r'\d'))) {
        final t = lines[i].trim();
        if (t.isNotEmpty) stationName = t;
      }
      date ??= ValueExtractors.extract(ValueType.date, lines[i]) as DateTime?;
    }

    double? volume;
    VolumeUnit? unit;
    for (var i = 0; i < lines.length; i++) {
      // On a `45.123 L @ 1.599/L` line the volume is the part before the @.
      final at = upper[i].indexOf('@');
      final seg = at >= 0 ? upper[i].substring(0, at) : upper[i];
      if (_priceLine.hasMatch(seg)) continue;
      if (!_volumeMarker.hasMatch(seg)) continue;
      final v = ValueExtractors.extract(ValueType.volume, seg);
      if (v is double) {
        volume = v;
        unit = seg.contains('GAL') ? VolumeUnit.gallon : VolumeUnit.litre;
        break;
      }
    }

    double? unitPrice;
    String? priceText;
    final at = upper.indexWhere((l) => l.contains('@'));
    if (at >= 0) {
      final after = lines[at].substring(lines[at].indexOf('@') + 1);
      unitPrice =
          ValueExtractors.extract(ValueType.unitPrice, after) as double?;
      if (unitPrice != null) priceText = after;
    }
    if (unitPrice == null) {
      for (var i = 0; i < lines.length; i++) {
        if (!_priceLine.hasMatch(upper[i])) continue;
        final v = ValueExtractors.extract(ValueType.unitPrice, lines[i]);
        if (v is double) {
          unitPrice = v;
          priceText = lines[i];
          break;
        }
      }
    }
    // A price printed with a ¢ or C/L marker is cents per litre, whether or
    // not the arithmetic check can run.
    final cents = priceText == null
        ? null
        : _centsPrice.firstMatch(priceText)?.group(1);
    if (unitPrice != null &&
        cents != null &&
        double.parse(cents) == unitPrice) {
      unitPrice = unitPrice / 100;
    }

    double? total;
    var totalAt = lines.length;
    for (var i = lines.length - 1; i >= 0; i--) {
      if (upper[i].contains('TOTAL') && !upper[i].contains('SUBTOTAL')) {
        total = ValueExtractors.extract(ValueType.money, lines[i]) as double?;
        if (total != null) {
          totalAt = i;
          break;
        }
      }
    }
    double? subtotal;
    for (var i = 0; i < totalAt; i++) {
      if (upper[i].contains('FUEL') || upper[i].contains('SUBTOTAL')) {
        final m = ValueExtractors.extract(ValueType.money, lines[i]);
        if (m is double) {
          subtotal = m;
          break;
        }
      }
    }

    String? grade;
    for (final l in lines) {
      final m = _grade.firstMatch(l);
      if (m != null) {
        grade = m.group(0);
        break;
      }
    }

    final discounts = <FuelDiscount>[];
    for (var i = 0; i < lines.length; i++) {
      if (!_discountLine.hasMatch(upper[i])) continue;
      final m = ValueExtractors.extract(ValueType.money, lines[i]);
      if (m is! double) continue;
      final label = lines[i].split(RegExp(r'[-−$\d]')).first.trim();
      discounts.add(
        FuelDiscount(label.isEmpty ? lines[i].trim() : label, m.abs()),
      );
    }

    String? receiptNumber;
    for (var i = 0; i < lines.length; i++) {
      if (!_numberLine.hasMatch(upper[i])) continue;
      final n = ValueExtractors.extract(ValueType.integer, lines[i]);
      if (n is String) {
        receiptNumber = n;
        break;
      }
    }

    // Without any fuel quantity or amount this is not a fuel receipt.
    if (volume == null &&
        unitPrice == null &&
        total == null &&
        subtotal == null) {
      return null;
    }
    return withAcceptedUnitPrice(
      FuelReceiptDraft(
        source: DraftSource.onDeviceParser,
        stationName: stationName,
        grade: grade,
        receiptNumber: receiptNumber,
        rawText: lines.join('\n'),
        date: date,
        volume: volume,
        unitPrice: unitPrice,
        subtotal: subtotal,
        total: total,
        volumeUnit: unit,
        discounts: discounts,
      ),
    );
  }
}
