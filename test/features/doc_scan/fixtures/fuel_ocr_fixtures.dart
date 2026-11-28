import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';

// Synthetic receipts; no real data.
const costcoLike = OcrText([
  'COSTCO WHOLESALE',
  'GAS STATION #123',
  '11/25/2026 14:32',
  'PUMP 04 REGULAR',
  'LITRES 45.123 L',
  'PRICE/L @ 1.599',
  'FUEL 72.15',
  'MEMBER DISCOUNT -1.20',
  'TOTAL 70.95',
  'INVOICE 000456',
]);

const petroLike = OcrText([
  'PETRO-CANADA',
  '1234 MAIN ST',
  'GAS REG',
  'VOLUME 40.000 L',
  'PRICE 159.9 ¢/L',
  'TOTAL \$63.96',
  'AUTH # 778899',
]);

/// Volume and price on one line, the price in cents per litre.
const combinedCentsLike = OcrText([
  'CORNER FUELS',
  '45.123 L @ 159.9 ¢/L',
  'TOTAL 72.15',
]);

/// Volume and price on one line, the price in dollars per litre.
const combinedDollarsLike = OcrText([
  'CORNER FUELS',
  '45.123 L @ 1.599/L',
  'TOTAL 72.15',
]);

/// A cents price whose amount line is missing, so no check can run.
const centsNoAmountLike = OcrText(['CORNER FUELS', 'PRICE 159.9 ¢/L']);

const noHeader = OcrText(['12.50', '3.999', '45.00']);

const costcoLikeProfile = ScanProfile(
  id: 'p-costco',
  docType: 'fuelReceipt',
  name: 'Costco',
  matchKeywords: ['COSTCO WHOLESALE'],
  fields: {
    FuelField.volume: FieldRule(
      labels: ['LITRES'],
      valueType: ValueType.volume,
    ),
    FuelField.unitPrice: FieldRule(
      labels: ['PRICE/L'],
      valueType: ValueType.unitPrice,
    ),
    FuelField.subtotal: FieldRule(labels: ['FUEL'], valueType: ValueType.money),
    FuelField.total: FieldRule(labels: ['TOTAL'], valueType: ValueType.money),
    FuelField.grade: FieldRule(labels: ['PUMP 04'], valueType: ValueType.text),
    FuelField.receiptNumber: FieldRule(
      labels: ['INVOICE'],
      valueType: ValueType.integer,
    ),
  },
  discountLabels: ['MEMBER DISCOUNT'],
  gradeMap: {'REGULAR': 'Regular'},
  currency: 'CAD',
);

const petroLikeProfile = ScanProfile(
  id: 'p-petro',
  docType: 'fuelReceipt',
  name: 'Petro',
  matchKeywords: ['PETRO-CANADA'],
  fields: {
    FuelField.volume: FieldRule(
      labels: ['VOLUME'],
      valueType: ValueType.volume,
    ),
    FuelField.unitPrice: FieldRule(
      labels: ['PRICE'],
      valueType: ValueType.unitPrice,
    ),
    FuelField.total: FieldRule(labels: ['TOTAL'], valueType: ValueType.money),
    FuelField.grade: FieldRule(labels: ['GAS'], valueType: ValueType.text),
  },
  priceInCents: true,
  gradeMap: {'REG': 'Regular'},
);
