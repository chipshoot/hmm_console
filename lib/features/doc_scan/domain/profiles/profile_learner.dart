import '../../../../core/util/uuid.dart';
import '../ocr_text.dart';
import '../receipts/fuel/fuel_receipt_draft.dart';
import '../receipts/fuel/fuel_saved_values.dart';
import 'ai_profile_block.dart';
import 'profile_parser.dart';
import 'scan_profile.dart';

/// Result of a learning step. A profile holds labels and mappings only, never
/// receipt values.
final class ProfileUpdate {
  const ProfileUpdate({
    required this.profile,
    required this.definitionChanged,
    required this.replayMatched,
  });

  final ScanProfile profile;
  final bool definitionChanged;
  final bool replayMatched;
}

ValueType fuelValueTypeOf(FuelField f) => switch (f) {
  FuelField.volume => ValueType.volume,
  FuelField.unitPrice => ValueType.unitPrice,
  FuelField.subtotal || FuelField.total => ValueType.money,
  FuelField.date => ValueType.date,
  FuelField.receiptNumber => ValueType.integer,
  FuelField.stationName ||
  FuelField.stationAddress ||
  FuelField.grade => ValueType.text,
};

/// Whether a parsed and a saved value are the same. Money and unit price
/// within 0.005, volume within 0.01, text and integer upper-case trimmed,
/// dates by day.
bool fuelValuesAgree(FuelField f, Object? a, Object? b) {
  if (a == null || b == null) return a == null && b == null;
  switch (f) {
    case FuelField.date:
      if (a is! DateTime || b is! DateTime) return false;
      return a.year == b.year && a.month == b.month && a.day == b.day;
    case FuelField.volume:
    case FuelField.unitPrice:
    case FuelField.subtotal:
    case FuelField.total:
      if (a is! num || b is! num) return false;
      final tol = f == FuelField.volume ? 0.01 : 0.005;
      return (a - b).abs() <= tol + 1e-9;
    case FuelField.stationName:
    case FuelField.stationAddress:
    case FuelField.grade:
    case FuelField.receiptNumber:
      return a.toString().trim().toUpperCase() ==
          b.toString().trim().toUpperCase();
  }
}

Object? _draftValue(FuelReceiptDraft d, FuelField f) => switch (f) {
  FuelField.stationName => d.stationName,
  FuelField.stationAddress => d.stationAddress,
  FuelField.date => d.date,
  FuelField.volume => d.volume,
  FuelField.unitPrice => d.unitPrice,
  FuelField.subtotal => d.subtotal,
  FuelField.total => d.total,
  FuelField.grade => d.grade,
  FuelField.receiptNumber => d.receiptNumber,
};

String _two(int n) => n.toString().padLeft(2, '0');

final _symbolToken = RegExp(r'^[\$¢L/@]+$');

/// Turns recognised text plus AI hints or saved values into [ScanProfile]s,
/// and updates trust.
final class ProfileLearner {
  ProfileLearner({String Function()? newId}) : _newId = newId ?? generateUuid;

  final String Function() _newId;

  ScanProfile fromAi(OcrText text, AiProfileBlock block) {
    final fields = <FuelField, FieldRule>{
      for (final e in block.labels.entries)
        if (e.value.isNotEmpty)
          e.key: FieldRule(labels: e.value, valueType: fuelValueTypeOf(e.key)),
    };
    return ScanProfile(
      id: _newId(),
      docType: 'fuelReceipt',
      name: block.name ?? _firstNonNumeric(text) ?? '',
      matchKeywords: block.keywords,
      fields: fields,
      priceInCents: block.priceInCents,
      discountLabels: block.discountLabels,
      status: ProfileStatus.draft,
      origin: ProfileOrigin.ai,
    );
  }

  /// On-device learning: a field is learned only when its saved value is on
  /// exactly one line.
  ScanProfile? fromSave(OcrText text, FuelSavedValues saved) {
    final keywords = <String>[];
    for (final l in text.lines) {
      if (keywords.isNotEmpty) break;
      if (l.trim().isEmpty || RegExp(r'\d').hasMatch(l)) continue;
      keywords.add(l.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase());
    }
    if (keywords.isEmpty) return null;

    final values = {...saved.values};
    if (saved.grade.isNotEmpty) values[FuelField.grade] = saved.grade;
    final fields = <FuelField, FieldRule>{};
    var cents = false;
    for (final e in values.entries) {
      final v = e.value;
      if (v == null) continue;
      final variants = _variants(e.key, v);
      final hits = <int>[];
      var centsHit = false;
      for (var i = 0; i < text.lines.length; i++) {
        final line = text.lines[i];
        final up = line.toUpperCase();
        for (final x in variants) {
          if (line.contains(x.text) || up.contains(x.text.toUpperCase())) {
            hits.add(i);
            centsHit = x.cents;
            break;
          }
        }
      }
      if (hits.length != 1) continue;
      final i = hits.single;
      final valueTokens = v is String
          ? v.toUpperCase().split(RegExp(r'\s+')).toSet()
          : const <String>{};
      var label = _words(text.lines[i], exclude: valueTokens);
      if (label.isEmpty && i > 0) label = _words(text.lines[i - 1]);
      if (label.isEmpty) continue;
      fields[e.key] = FieldRule(
        labels: [label],
        valueType: fuelValueTypeOf(e.key),
      );
      if (centsHit) cents = true;
    }
    if (fields.isEmpty) return null;
    return ScanProfile(
      id: _newId(),
      docType: 'fuelReceipt',
      name: keywords.first,
      matchKeywords: keywords,
      fields: fields,
      priceInCents: cents,
      stationId: saved.stationId,
      status: ProfileStatus.draft,
      origin: ProfileOrigin.device,
    );
  }

  ProfileUpdate afterSave(
    ScanProfile profile,
    OcrText text,
    FuelSavedValues saved, {
    required bool aiAgreed,
    required ProfileUsage usage,
  }) {
    final parser = ProfileParser();
    final draft = parser.parse(text, profile);
    // A grade difference corrects gradeMap below instead of dropping the rule.
    final disagree = <FuelField>[];
    var compared = 0;
    for (final e in profile.fields.entries) {
      if (e.key == FuelField.grade) continue;
      final want = saved.values[e.key];
      if (want == null) continue;
      compared++;
      final got = draft == null ? null : _draftValue(draft, e.key);
      if (!fuelValuesAgree(e.key, got, want)) disagree.add(e.key);
    }
    final matched = compared > 0 && disagree.isEmpty;

    var fields = profile.fields;
    if (disagree.isNotEmpty) {
      fields = {
        for (final e in fields.entries)
          if (!disagree.contains(e.key)) e.key: e.value,
      };
    }
    var status = profile.status;
    if (matched && (aiAgreed || usage.replayMatches >= 1)) {
      status = ProfileStatus.trusted;
    }

    var gradeMap = profile.gradeMap;
    if (profile.fields.containsKey(FuelField.grade) && saved.grade.isNotEmpty) {
      final raw = parser
          .parse(text, profile.copyWith(gradeMap: const {}))
          ?.grade;
      final mapped = draft?.grade;
      if (raw != null &&
          !fuelValuesAgree(FuelField.grade, mapped, saved.grade)) {
        gradeMap = {...gradeMap, raw: saved.grade};
      }
    }
    var stationId = profile.stationId;
    if (saved.stationId != null && saved.stationId != stationId) {
      stationId = saved.stationId;
    }

    final changed =
        disagree.isNotEmpty ||
        status != profile.status ||
        stationId != profile.stationId ||
        gradeMap != profile.gradeMap;
    return ProfileUpdate(
      profile: changed
          ? profile.copyWith(
              fields: fields,
              status: status,
              gradeMap: gradeMap,
              stationId: stationId,
            )
          : profile,
      definitionChanged: changed,
      replayMatched: matched,
    );
  }

  ProfileUpdate afterFailedCheck(ScanProfile profile, ProfileUsage usage) {
    if (profile.status == ProfileStatus.trusted && usage.failStreak + 1 >= 3) {
      return ProfileUpdate(
        profile: profile.copyWith(status: ProfileStatus.draft),
        definitionChanged: true,
        replayMatched: false,
      );
    }
    return ProfileUpdate(
      profile: profile,
      definitionChanged: false,
      replayMatched: false,
    );
  }

  String? _firstNonNumeric(OcrText text) {
    for (final l in text.lines) {
      final t = l.trim();
      if (t.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(t)) return t;
    }
    return null;
  }

  /// Words without a digit, minus symbol-only tokens such as `$ ¢ L / @`
  /// (and `¢/L`); `PRICE/L` stays.
  String _words(String line, {Set<String> exclude = const {}}) => [
    for (final t in line.trim().split(RegExp(r'\s+')))
      if (t.isNotEmpty &&
          !RegExp(r'\d').hasMatch(t) &&
          !_symbolToken.hasMatch(t) &&
          !exclude.contains(t.toUpperCase()))
        t,
  ].join(' ');

  List<({String text, bool cents})> _variants(FuelField f, Object v) {
    switch (v) {
      case final double d when f == FuelField.volume:
        return [
          (text: d.toStringAsFixed(3), cents: false),
          (text: d.toStringAsFixed(2), cents: false),
        ];
      case final double d when f == FuelField.unitPrice:
        return [
          (text: d.toStringAsFixed(3), cents: false),
          (text: (d * 100).toStringAsFixed(1), cents: true),
        ];
      case final double d:
        return [
          (text: d.toStringAsFixed(2), cents: false),
          (text: '\$${d.toStringAsFixed(2)}', cents: false),
        ];
      case final DateTime d:
        final y = d.year.toString();
        return [
          (text: '$y-${_two(d.month)}-${_two(d.day)}', cents: false),
          (text: '$y/${_two(d.month)}/${_two(d.day)}', cents: false),
          (text: '${_two(d.month)}/${_two(d.day)}/$y', cents: false),
          (
            text: '${_two(d.month)}/${_two(d.day)}/${_two(d.year % 100)}',
            cents: false,
          ),
        ];
      case final String s when s.trim().isNotEmpty:
        return [
          (text: s.trim(), cents: false),
          (text: s.trim().toUpperCase(), cents: false),
        ];
      default:
        return const [];
    }
  }
}
