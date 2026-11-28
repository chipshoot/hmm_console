import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/apply_fuel_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_saved_values.dart';
import 'package:hmm_console/features/gas_log/domain/entities/gas_station.dart';
import 'package:hmm_console/features/settings/domain/gas_log_units.dart';

final today = DateTime(2026, 11, 27);
final receiptDate = DateTime(2026, 11, 20);

ScanProfile _profile({
  Map<String, String> gradeMap = const {},
  String? stationId,
}) => ScanProfile(
  id: 'p',
  docType: 'fuelReceipt',
  name: 'P',
  matchKeywords: const ['x'],
  fields: const {},
  gradeMap: gradeMap,
  stationId: stationId,
);

FuelFormValues newForm({
  Set<FuelField> touched = const {},
  DateTime? date,
  String grade = 'Regular',
  double? fuel,
  double? unitPrice,
  double? totalPrice,
  String? receiptNumber,
  String? comment,
  GasStation? station,
}) => FuelFormValues(
  date: date ?? today,
  fuel: fuel,
  unitPrice: unitPrice,
  totalPrice: totalPrice,
  grade: grade,
  receiptNumber: receiptNumber,
  comment: comment,
  station: station,
  touched: touched,
  isNew: true,
);

FuelReceiptDraft d({
  double? volume,
  VolumeUnit? unit,
  double? unitPrice,
  double? subtotal,
  double? total,
  String? grade,
  String? stationName,
  String? stationAddress,
  String? rawText,
  String? currency,
  String? receiptNumber,
  DateTime? date,
  List<FuelDiscount> discounts = const [],
}) => FuelReceiptDraft(
  source: DraftSource.onDeviceParser,
  volume: volume,
  volumeUnit: unit,
  unitPrice: unitPrice,
  subtotal: subtotal,
  total: total,
  grade: grade,
  stationName: stationName,
  stationAddress: stationAddress,
  rawText: rawText,
  currency: currency,
  receiptNumber: receiptNumber,
  date: date,
  discounts: discounts,
);

FuelApplyContext ctx({
  FuelUnit unit = FuelUnit.liter,
  CurrencyCode cur = CurrencyCode.cad,
  List<GasStation> stations = const [],
  List<String> grades = const ['Regular', 'Premium', 'Diesel'],
  ScanProfile? profile,
}) => FuelApplyContext(
  fuelUnit: unit,
  currency: cur,
  stations: stations,
  gradeOptions: grades,
  profile: profile,
);

final costcoDraft = d(
  volume: 50.0,
  unit: VolumeUnit.litre,
  unitPrice: 1.419,
  subtotal: 72.15,
  total: 70.95,
  date: receiptDate,
  receiptNumber: 'R1',
  currency: 'CAD',
);

void main() {
  test(
    'new log: untouched defaults (today, Regular, auto total) are filled',
    () {
      final r = applyFuelDraft(
        newForm(totalPrice: 1.0),
        d(
          date: receiptDate,
          grade: 'Premium',
          total: 70.95,
          volume: 50,
          unit: VolumeUnit.litre,
        ),
        ctx(),
      );
      expect(r.values.date, receiptDate);
      expect(r.values.grade, 'Premium');
      expect(r.values.totalPrice, 70.95);
      expect(r.values.fuel, 50);
    },
  );

  test('a scanned date after today is not filled or counted', () {
    final r = applyFuelDraft(
      newForm(),
      d(date: DateTime.now().add(const Duration(days: 3))),
      ctx(),
    );
    expect(r.values.date, today);
    expect(r.filledCount, 0);
  });

  test('a scanned date before 2000 is not filled or counted', () {
    final r = applyFuelDraft(newForm(), d(date: DateTime(1999, 12, 31)), ctx());
    expect(r.values.date, today);
    expect(r.filledCount, 0);
  });

  test('a scanned date later today is filled', () {
    final now = DateTime.now();
    final late = DateTime(now.year, now.month, now.day, 23, 59);
    final r = applyFuelDraft(newForm(), d(date: late), ctx());
    expect(r.values.date, late);
    expect(r.filledCount, 1);
  });

  test('new log: touched date is kept', () {
    final r = applyFuelDraft(
      newForm(touched: {FuelField.date}),
      costcoDraft,
      ctx(),
    );
    expect(r.values.date, today);
  });

  test('edit: only blanks are filled; date/grade/total kept', () {
    final form = FuelFormValues(
      date: today,
      grade: 'Regular',
      totalPrice: 10,
      fuel: null,
      unitPrice: null,
      receiptNumber: ' ',
      touched: const {},
      isNew: false,
    );
    final r = applyFuelDraft(
      form,
      costcoDraft.copyWith(grade: 'Premium'),
      ctx(),
    );
    expect(r.values.date, today);
    expect(r.values.grade, 'Regular');
    expect(r.values.totalPrice, 10);
    expect(r.values.fuel, 50);
    expect(r.values.receiptNumber, 'R1');
    expect(r.totalSetManually, isFalse);
  });

  test('total = amount paid and marks totalSetManually', () {
    final r = applyFuelDraft(newForm(), costcoDraft, ctx());
    expect(r.values.totalPrice, 70.95);
    expect(r.totalSetManually, isTrue);
  });

  test('total falls back to subtotal', () {
    final r = applyFuelDraft(newForm(), d(subtotal: 72.15), ctx());
    expect(r.values.totalPrice, 72.15);
  });

  test('litre receipt on gallon form converts volume and price', () {
    final r = applyFuelDraft(
      newForm(),
      d(volume: 37.854, unit: VolumeUnit.litre, unitPrice: 1.50),
      ctx(unit: FuelUnit.gallon),
    );
    expect(r.values.fuel, closeTo(10.0, 0.001));
    expect(r.values.unitPrice, closeTo(5.678, 0.001));
  });

  test('null receipt unit means no conversion', () {
    final r = applyFuelDraft(
      newForm(),
      d(volume: 10, unitPrice: 2),
      ctx(unit: FuelUnit.gallon),
    );
    expect(r.values.fuel, 10);
    expect(r.values.unitPrice, 2);
  });

  test('grade via gradeMap, then exact option, else unchanged', () {
    final p = _profile(gradeMap: {'UNL 87': 'Regular'});
    expect(
      applyFuelDraft(
        newForm(),
        d(grade: 'unl 87'),
        ctx(profile: p),
      ).values.grade,
      'Regular',
    );
    expect(
      applyFuelDraft(newForm(), d(grade: 'premium'), ctx()).values.grade,
      'Premium',
    );
    final r = applyFuelDraft(newForm(), d(grade: 'Mystery'), ctx());
    expect(r.values.grade, 'Regular');
  });

  test('station by profile id, then name contains, else unmatched', () {
    const a = GasStation(id: 1, name: 'Costco Gas');
    const b = GasStation(id: 2, name: 'Shell');
    final st = [a, b];
    expect(
      applyFuelDraft(
        newForm(),
        d(stationName: 'whatever'),
        ctx(
          stations: st,
          profile: _profile(stationId: '2'),
        ),
      ).values.station,
      b,
    );
    expect(
      applyFuelDraft(
        newForm(),
        d(stationName: 'COSTCO GAS #123'.toLowerCase().replaceAll(' #123', '')),
        ctx(stations: st),
      ).values.station,
      a,
    );
    expect(
      applyFuelDraft(
        newForm(),
        d(stationName: 'costco'),
        ctx(stations: st),
      ).values.station,
      a,
    );
    final r = applyFuelDraft(
      newForm(),
      d(stationName: 'Esso'),
      ctx(stations: st),
    );
    expect(r.values.station, isNull);
    expect(r.unmatchedStationName, 'Esso');
  });

  group('two stations of one chain', () {
    // The owner's stations, as saved.
    const dundas = GasStation(
      id: 2,
      name: 'Costco Dundas',
      address: 'RBC drive thru',
      city: 'Mississauga',
      zipCode: 'L4X 2Z2',
    );
    const hartland = GasStation(
      id: 38,
      name: 'Costco Hartland Town Center',
      address: 'Rodeo Drive',
      city: 'Mississauga',
      zipCode: 'L5R 3S9',
    );
    // Hartland first: the old first-name-match rule picked it.
    final st = [hartland, dundas];

    test('the AI reply picks the station the receipt names', () {
      final r = applyFuelDraft(
        newForm(),
        d(
          stationName: 'Costco Wholesale',
          stationAddress: '1570 Dundas Street E, Mississauga, ON L4X 1L4',
        ),
        ctx(stations: st),
      );
      expect(r.values.station, dundas);
    });

    test('the phone reading picks it from the receipt text', () {
      final r = applyFuelDraft(
        newForm(),
        d(
          stationName: 'OSCO',
          rawText:
              'OSCO\nEWHOESALE\nCostco 1169\n1570 Dundas street E\n'
              'Mississauga, ON L4X 1L4\nLitres: 38.985',
        ),
        ctx(stations: st),
      );
      expect(r.values.station, dundas);
    });

    test('the receipt beats the station a chain profile remembers', () {
      final r = applyFuelDraft(
        newForm(),
        d(stationName: 'Costco', stationAddress: '1570 Dundas Street E'),
        ctx(
          stations: st,
          profile: _profile(stationId: '38'),
        ),
      );
      expect(r.values.station, dundas);
    });

    test('a receipt that fits both equally picks neither', () {
      final r = applyFuelDraft(
        newForm(),
        d(stationName: 'Costco Wholesale'),
        ctx(stations: st),
      );
      expect(r.values.station, isNull);
      expect(r.unmatchedStationName, 'Costco Wholesale');
    });
  });

  test('profile station id not in stations is never invented', () {
    final r = applyFuelDraft(
      newForm(),
      d(),
      ctx(
        stations: const [GasStation(id: 1, name: 'A')],
        profile: _profile(stationId: '9'),
      ),
    );
    expect(r.values.station, isNull);
  });

  test('discount line appended to existing comment', () {
    final disc = [const FuelDiscount('Gas Discount', 1.2)];
    final r1 = applyFuelDraft(newForm(), d(discounts: disc), ctx());
    expect(r1.values.comment, 'Discounts: Gas Discount −1.20');
    expect(r1.discountLine, 'Discounts: Gas Discount −1.20');
    final r2 = applyFuelDraft(
      newForm(comment: 'hello'),
      d(discounts: disc),
      ctx(),
    );
    expect(r2.values.comment, 'hello\nDiscounts: Gas Discount −1.20');
  });

  test('currency mismatch flagged, values not converted', () {
    final r = applyFuelDraft(
      newForm(),
      d(total: 50, currency: 'usd'),
      ctx(cur: CurrencyCode.cad),
    );
    expect(r.currencyMismatch, isTrue);
    expect(r.values.totalPrice, 50);
    expect(
      applyFuelDraft(newForm(), d(currency: 'cad'), ctx()).currencyMismatch,
      isFalse,
    );
  });

  test('filledCount counts written fields', () {
    final r = applyFuelDraft(newForm(), costcoDraft, ctx());
    // date, fuel, unitPrice, totalPrice, receiptNumber
    expect(r.filledCount, 5);
  });

  test('FuelSavedValues.fromForm converts back to receipt units', () {
    final form = newForm(
      fuel: 10,
      unitPrice: 5.678,
      totalPrice: 56.78,
      station: const GasStation(id: 7, name: 'X'),
      receiptNumber: 'R9',
    ).copyWith(grade: 'Premium');
    final s = FuelSavedValues.fromForm(
      form,
      receiptUnit: VolumeUnit.litre,
      formUnit: FuelUnit.gallon,
    );
    expect(s.values[FuelField.volume] as double, closeTo(37.854, 0.01));
    expect(s.values[FuelField.unitPrice] as double, closeTo(1.5, 0.001));
    expect(s.values[FuelField.total], 56.78);
    expect(s.values[FuelField.receiptNumber], 'R9');
    expect(s.stationId, '7');
    expect(s.grade, 'Premium');
  });

  test('FuelSavedValues.fromForm maps a blank receipt number to null', () {
    for (final rn in ['', '  ']) {
      final s = FuelSavedValues.fromForm(
        newForm(receiptNumber: rn),
        receiptUnit: VolumeUnit.litre,
        formUnit: FuelUnit.liter,
      );
      expect(s.values[FuelField.receiptNumber], isNull);
    }
  });
}
