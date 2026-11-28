import '../../doc_ai_policy.dart';
import '../../document_type.dart';
import '../../profiles/ai_profile_block.dart';

enum FuelField {
  stationName,
  stationAddress,
  date,
  volume,
  unitPrice,
  subtotal,
  total,
  grade,
  receiptNumber,
}

enum VolumeUnit { litre, gallon }

final class FuelDiscount {
  const FuelDiscount(this.label, this.amount);

  final String label;
  final double amount;
}

final class FuelReceiptDraft implements DocDraft {
  const FuelReceiptDraft({
    required this.source,
    this.stationName,
    this.stationAddress,
    this.grade,
    this.receiptNumber,
    this.currency,
    this.rawText,
    this.date,
    this.volume,
    this.unitPrice,
    this.subtotal,
    this.total,
    this.volumeUnit,
    this.discounts = const [],
    this.profileId,
    this.aiProfile,
  });

  final DraftSource source;
  final String? stationName;
  final String? stationAddress;
  final String? grade;
  final String? receiptNumber;
  final String? currency;
  @override
  final String? rawText;
  final DateTime? date;
  final double? volume;
  final double? unitPrice;
  final double? subtotal;
  final double? total;
  final VolumeUnit? volumeUnit;
  final List<FuelDiscount> discounts;
  final String? profileId;
  final AiProfileBlock? aiProfile;

  @override
  DraftSource get draftSource => source;

  @override
  bool get isEmpty =>
      stationName == null &&
      stationAddress == null &&
      grade == null &&
      receiptNumber == null &&
      currency == null &&
      date == null &&
      volume == null &&
      unitPrice == null &&
      subtotal == null &&
      total == null &&
      volumeUnit == null &&
      discounts.isEmpty;

  FuelReceiptDraft copyWith({
    DraftSource? source,
    String? stationName,
    String? stationAddress,
    String? grade,
    String? receiptNumber,
    String? currency,
    String? rawText,
    DateTime? date,
    double? volume,
    double? unitPrice,
    double? subtotal,
    double? total,
    VolumeUnit? volumeUnit,
    List<FuelDiscount>? discounts,
    String? profileId,
    AiProfileBlock? aiProfile,
  }) => FuelReceiptDraft(
    source: source ?? this.source,
    stationName: stationName ?? this.stationName,
    stationAddress: stationAddress ?? this.stationAddress,
    grade: grade ?? this.grade,
    receiptNumber: receiptNumber ?? this.receiptNumber,
    currency: currency ?? this.currency,
    rawText: rawText ?? this.rawText,
    date: date ?? this.date,
    volume: volume ?? this.volume,
    unitPrice: unitPrice ?? this.unitPrice,
    subtotal: subtotal ?? this.subtotal,
    total: total ?? this.total,
    volumeUnit: volumeUnit ?? this.volumeUnit,
    discounts: discounts ?? this.discounts,
    profileId: profileId ?? this.profileId,
    aiProfile: aiProfile ?? this.aiProfile,
  );
}

/// Fills null scalars of [primary] from [fallback]; never overwrites.
FuelReceiptDraft mergeFuel(
  FuelReceiptDraft primary,
  FuelReceiptDraft fallback,
) => FuelReceiptDraft(
  source: primary.source,
  stationName: primary.stationName ?? fallback.stationName,
  stationAddress: primary.stationAddress ?? fallback.stationAddress,
  grade: primary.grade ?? fallback.grade,
  receiptNumber: primary.receiptNumber ?? fallback.receiptNumber,
  currency: primary.currency ?? fallback.currency,
  rawText: primary.rawText ?? fallback.rawText,
  date: primary.date ?? fallback.date,
  volume: primary.volume ?? fallback.volume,
  unitPrice: primary.unitPrice ?? fallback.unitPrice,
  subtotal: primary.subtotal ?? fallback.subtotal,
  total: primary.total ?? fallback.total,
  volumeUnit: primary.volumeUnit ?? fallback.volumeUnit,
  discounts: primary.discounts.isNotEmpty
      ? primary.discounts
      : fallback.discounts,
  profileId: primary.profileId ?? fallback.profileId,
  aiProfile: primary.aiProfile ?? fallback.aiProfile,
);
