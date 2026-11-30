import '../../../core/data/attachments/attachment_ref.dart';
import '../domain/health_card.dart';

/// JSON for the health card note, the same shape rules as the driver's
/// licence: photo refs live on the note's attachments; the body stores only
/// their paths. Keys this build doesn't know are kept.
class HealthCardCodec {
  const HealthCardCodec._();

  static const frontImagePathKey = 'frontImagePath';
  static const backImagePathKey = 'backImagePath';

  static const _knownKeys = <String>{
    'province',
    'number',
    'versionCode',
    'issuedDate',
    'expiryDate',
    frontImagePathKey,
    backImagePathKey,
  };

  static Map<String, dynamic> toMap(HealthCard c) => {
    // Preserved keys first, so a typed field overwrites them.
    ...c.extraFields,
    if (c.province != null) 'province': c.province,
    if (c.number != null) 'number': c.number,
    if (c.versionCode != null) 'versionCode': c.versionCode,
    if (c.issuedDate != null) 'issuedDate': c.issuedDate!.toIso8601String(),
    if (c.expiryDate != null) 'expiryDate': c.expiryDate!.toIso8601String(),
    if (c.frontImage != null) frontImagePathKey: c.frontImage!.path,
    if (c.backImage != null) backImagePathKey: c.backImage!.path,
  };

  static HealthCard fromMap(
    Map<String, dynamic> m,
    NoteAttachments attachments,
  ) {
    final all = <VaultRef>[
      ...attachments.images.whereType<VaultRef>(),
      ...attachments.files.whereType<VaultRef>(),
    ];
    // A path whose bytes are gone reads as no photo, not an error.
    VaultRef? byPath(Object? raw) {
      final path = _str(raw);
      if (path == null) return null;
      for (final r in all) {
        if (r.path == path) return r;
      }
      return null;
    }

    return HealthCard(
      province: _str(m['province']),
      number: _str(m['number']),
      versionCode: _str(m['versionCode']),
      issuedDate: _date(m['issuedDate']),
      expiryDate: _date(m['expiryDate']),
      frontImage: byPath(m[frontImagePathKey]),
      backImage: byPath(m[backImagePathKey]),
      extraFields: {
        for (final e in m.entries)
          if (!_knownKeys.contains(e.key)) e.key: e.value,
      },
    );
  }

  static String? _str(Object? v) => v is String ? v : null;

  static DateTime? _date(Object? v) {
    final s = _str(v);
    return s == null ? null : DateTime.tryParse(s);
  }
}
