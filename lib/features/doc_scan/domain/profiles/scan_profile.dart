import '../receipts/fuel/fuel_receipt_draft.dart';

enum ValueType { money, volume, unitPrice, date, text, integer }

enum RulePosition { sameLine, nextLine }

enum ProfileStatus { draft, trusted }

enum ProfileOrigin { ai, device }

T? _byName<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

/// Where one field's value sits: labels only, never receipt values.
final class FieldRule {
  const FieldRule({
    required this.labels,
    required this.valueType,
    this.position = RulePosition.sameLine,
  });

  /// Literal, matched case-insensitively.
  final List<String> labels;
  final ValueType valueType;
  final RulePosition position;

  Map<String, dynamic> toJson() => {
    'labels': labels,
    'valueType': valueType.name,
    'position': position.name,
  };

  /// Null when the rule is unusable.
  static FieldRule? tryFromJson(Object? j) {
    if (j is! Map) return null;
    final raw = j['labels'];
    if (raw is! List) return null;
    final labels = [
      for (final l in raw)
        if (l is String && l.trim().isNotEmpty) l,
    ];
    if (labels.isEmpty) return null;
    final type = _byName(ValueType.values, j['valueType']);
    if (type == null) return null;
    return FieldRule(
      labels: labels,
      valueType: type,
      position:
          _byName(RulePosition.values, j['position']) ?? RulePosition.sameLine,
    );
  }
}

/// Synced definition. Immutable; changes go through copyWith + repository.
/// Holds labels and mappings only, never values read from a receipt.
final class ScanProfile {
  const ScanProfile({
    required this.id,
    required this.docType,
    required this.name,
    required this.matchKeywords,
    required this.fields,
    this.priceInCents = false,
    this.currency,
    this.gradeMap = const {},
    this.stationId,
    this.discountLabels = const [],
    this.status = ProfileStatus.draft,
    this.origin = ProfileOrigin.device,
  });

  factory ScanProfile.fromJson(Map<String, dynamic> j) {
    final fields = <FuelField, FieldRule>{};
    final rawFields = j['fields'];
    if (rawFields is Map) {
      for (final e in rawFields.entries) {
        final f = _byName(FuelField.values, e.key);
        final r = FieldRule.tryFromJson(e.value);
        if (f != null && r != null) fields[f] = r;
      }
    }
    List<String> strings(Object? v) => [
      if (v is List)
        for (final s in v)
          if (s is String) s,
    ];
    final gm = <String, String>{};
    final rawGm = j['gradeMap'];
    if (rawGm is Map) {
      for (final e in rawGm.entries) {
        if (e.key is String && e.value is String) {
          gm[e.key as String] = e.value as String;
        }
      }
    }
    return ScanProfile(
      id: j['id'] as String? ?? '',
      docType: j['docType'] as String? ?? '',
      name: j['name'] as String? ?? '',
      matchKeywords: strings(j['matchKeywords']),
      fields: fields,
      priceInCents: j['priceInCents'] == true,
      currency: j['currency'] as String?,
      gradeMap: gm,
      stationId: j['stationId'] as String?,
      discountLabels: strings(j['discountLabels']),
      status: _byName(ProfileStatus.values, j['status']) ?? ProfileStatus.draft,
      origin:
          _byName(ProfileOrigin.values, j['origin']) ?? ProfileOrigin.device,
    );
  }

  final String id;
  final String docType;
  final String name;
  final List<String> matchKeywords;
  final Map<FuelField, FieldRule> fields;
  final bool priceInCents;
  final String? currency;

  /// Printed grade -> the owner's grade.
  final Map<String, String> gradeMap;
  final String? stationId;
  final List<String> discountLabels;
  final ProfileStatus status;
  final ProfileOrigin origin;

  ScanProfile copyWith({
    String? id,
    String? docType,
    String? name,
    List<String>? matchKeywords,
    Map<FuelField, FieldRule>? fields,
    bool? priceInCents,
    String? currency,
    Map<String, String>? gradeMap,
    String? stationId,
    List<String>? discountLabels,
    ProfileStatus? status,
    ProfileOrigin? origin,
  }) => ScanProfile(
    id: id ?? this.id,
    docType: docType ?? this.docType,
    name: name ?? this.name,
    matchKeywords: matchKeywords ?? this.matchKeywords,
    fields: fields ?? this.fields,
    priceInCents: priceInCents ?? this.priceInCents,
    currency: currency ?? this.currency,
    gradeMap: gradeMap ?? this.gradeMap,
    stationId: stationId ?? this.stationId,
    discountLabels: discountLabels ?? this.discountLabels,
    status: status ?? this.status,
    origin: origin ?? this.origin,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'docType': docType,
    'name': name,
    'matchKeywords': matchKeywords,
    'fields': {for (final e in fields.entries) e.key.name: e.value.toJson()},
    'priceInCents': priceInCents,
    'currency': currency,
    'gradeMap': gradeMap,
    'stationId': stationId,
    'discountLabels': discountLabels,
    'status': status.name,
    'origin': origin.name,
  };
}

/// Per-device counters; never synced.
final class ProfileUsage {
  const ProfileUsage({
    this.successCount = 0,
    this.failStreak = 0,
    this.replayMatches = 0,
    this.lastUsed,
  });

  const ProfileUsage.none()
    : successCount = 0,
      failStreak = 0,
      replayMatches = 0,
      lastUsed = null;

  factory ProfileUsage.fromJson(Map<String, dynamic> j) => ProfileUsage(
    successCount: (j['successCount'] as num?)?.toInt() ?? 0,
    failStreak: (j['failStreak'] as num?)?.toInt() ?? 0,
    replayMatches: (j['replayMatches'] as num?)?.toInt() ?? 0,
    lastUsed: j['lastUsed'] is String
        ? DateTime.tryParse(j['lastUsed'] as String)
        : null,
  );

  final int successCount;
  final int failStreak;
  final int replayMatches;
  final DateTime? lastUsed;

  Map<String, dynamic> toJson() => {
    'successCount': successCount,
    'failStreak': failStreak,
    'replayMatches': replayMatches,
    'lastUsed': lastUsed?.toIso8601String(),
  };
}
