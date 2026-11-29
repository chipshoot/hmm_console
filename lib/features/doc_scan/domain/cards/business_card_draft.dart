import '../doc_ai_policy.dart';
import '../document_type.dart';

/// What a phone number on a card is for, from its printed marker.
enum CardPhoneKind { mobile, work, fax, other }

class CardPhone {
  const CardPhone(this.number, [this.kind = CardPhoneKind.other]);

  final String number;
  final CardPhoneKind kind;

  @override
  bool operator ==(Object other) =>
      other is CardPhone && other.number == number && other.kind == kind;

  @override
  int get hashCode => Object.hash(number, kind);

  @override
  String toString() => 'CardPhone($number, ${kind.name})';
}

/// What one reader found on a business card. Every field is optional.
final class BusinessCardDraft implements DocDraft {
  const BusinessCardDraft({
    required this.source,
    this.fullName,
    this.familyName,
    this.givenName,
    this.englishName,
    this.organization,
    this.jobTitle,
    this.department,
    this.phones = const [],
    this.emails = const [],
    this.website,
    this.address,
    this.rawText,
  });

  final DraftSource source;

  /// The name as printed (any script).
  final String? fullName;

  /// Set when the reader knows the split (AI, QR code); otherwise derived.
  final String? familyName;
  final String? givenName;

  /// A Latin-script name printed on a Chinese card.
  final String? englishName;
  final String? organization;
  final String? jobTitle;
  final String? department;
  final List<CardPhone> phones;
  final List<String> emails;
  final String? website;
  final String? address;

  @override
  final String? rawText;

  @override
  DraftSource get draftSource => source;

  @override
  bool get isEmpty =>
      [
        fullName,
        familyName,
        givenName,
        englishName,
        organization,
        jobTitle,
        department,
        website,
        address,
      ].every((v) => v == null || v.trim().isEmpty) &&
      phones.isEmpty &&
      emails.isEmpty;

  /// A display name: [fullName], else the parts joined.
  String? get anyName {
    final f = fullName?.trim();
    if (f != null && f.isNotEmpty) return f;
    final parts = [
      givenName,
      familyName,
    ].map((p) => p?.trim() ?? '').where((p) => p.isNotEmpty);
    return parts.isEmpty ? null : parts.join(' ');
  }
}
