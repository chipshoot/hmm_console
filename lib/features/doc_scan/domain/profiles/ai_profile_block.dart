import '../receipts/fuel/fuel_receipt_draft.dart';

/// The profile hints an AI response carries alongside the fields.
final class AiProfileBlock {
  const AiProfileBlock({
    this.name,
    this.keywords = const [],
    this.labels = const {},
    this.priceInCents = false,
    this.discountLabels = const [],
  });

  /// Tolerant: null gives an empty block; unknown fields and non-string
  /// labels are dropped.
  factory AiProfileBlock.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AiProfileBlock();
    List<String> strings(Object? v) =>
        v is List ? v.whereType<String>().toList() : const [];

    final labels = <FuelField, List<String>>{};
    final raw = json['labels'];
    if (raw is Map) {
      for (final field in FuelField.values) {
        final list = strings(raw[field.name]);
        if (list.isNotEmpty) labels[field] = list;
      }
    }
    final name = json['name'];
    return AiProfileBlock(
      name: name is String ? name : null,
      keywords: strings(json['keywords']),
      labels: labels,
      priceInCents: json['priceInCents'] == true,
      discountLabels: strings(json['discountLabels']),
    );
  }

  final String? name;
  final List<String> keywords;
  final Map<FuelField, List<String>> labels;
  final bool priceInCents;
  final List<String> discountLabels;

  bool get isEmpty => keywords.isEmpty && labels.isEmpty;
}
