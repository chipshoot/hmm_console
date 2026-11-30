import 'dart:collection';

import '../../../core/data/attachments/attachment_ref.dart';

const _unset = Object();

/// The owner's health card. One per workspace, stored like the driver's
/// licence: details in a note, photos as sensitive (encrypted) vault refs.
/// Dates are calendar dates (local midnight).
class HealthCard {
  const HealthCard({
    this.province,
    this.number,
    this.versionCode,
    this.issuedDate,
    this.expiryDate,
    this.frontImage,
    this.backImage,
    Map<String, dynamic> extraFields = const {},
  }) : _extraFields = extraFields;

  final String? province;

  /// Digits only (e.g. `1234567890`).
  final String? number;
  final String? versionCode;
  final DateTime? issuedDate;
  final DateTime? expiryDate;
  final VaultRef? frontImage;
  final VaultRef? backImage;

  /// Keys a newer build wrote; written back unchanged.
  final Map<String, dynamic> _extraFields;
  Map<String, dynamic> get extraFields => UnmodifiableMapView(_extraFields);

  bool get hasImages => frontImage != null || backImage != null;

  /// Pass `null` to clear a field; leave it out to keep it.
  HealthCard copyWith({
    Object? province = _unset,
    Object? number = _unset,
    Object? versionCode = _unset,
    Object? issuedDate = _unset,
    Object? expiryDate = _unset,
    Object? frontImage = _unset,
    Object? backImage = _unset,
  }) => HealthCard(
    province: identical(province, _unset) ? this.province : province as String?,
    number: identical(number, _unset) ? this.number : number as String?,
    versionCode: identical(versionCode, _unset)
        ? this.versionCode
        : versionCode as String?,
    issuedDate: identical(issuedDate, _unset)
        ? this.issuedDate
        : issuedDate as DateTime?,
    expiryDate: identical(expiryDate, _unset)
        ? this.expiryDate
        : expiryDate as DateTime?,
    frontImage: identical(frontImage, _unset)
        ? this.frontImage
        : frontImage as VaultRef?,
    backImage: identical(backImage, _unset)
        ? this.backImage
        : backImage as VaultRef?,
    extraFields: _extraFields,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthCard &&
          other.province == province &&
          other.number == number &&
          other.versionCode == versionCode &&
          other.issuedDate == issuedDate &&
          other.expiryDate == expiryDate &&
          other.frontImage == frontImage &&
          other.backImage == backImage;

  @override
  int get hashCode => Object.hash(
    province,
    number,
    versionCode,
    issuedDate,
    expiryDate,
    frontImage,
    backImage,
  );
}
