import 'dart:io';

import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart'
    as mlkit;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/util/uuid.dart';
import '../../domain/cards/business_card_draft.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/scan_input.dart';

/// Finds a contact QR code (vCard / MECARD) on a card photo.
abstract interface class ContactCodeScanner {
  /// The code's contact as a draft; null when the photo has none.
  Future<BusinessCardDraft?> scan(ScanInput input);
}

/// ML Kit's barcode scanner, QR codes only. Runs on the phone.
class MlKitContactCodeScanner implements ContactCodeScanner {
  const MlKitContactCodeScanner();

  @override
  Future<BusinessCardDraft?> scan(ScanInput input) async {
    if (input.isPdf) return null;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'card-qr-${generateUuid()}.jpg'));
    await file.writeAsBytes(input.bytes);
    final scanner = mlkit.BarcodeScanner(formats: [mlkit.BarcodeFormat.qrCode]);
    try {
      final found = await scanner.processImage(
        mlkit.InputImage.fromFilePath(file.path),
      );
      for (final b in found) {
        final value = b.value;
        final draft = value is mlkit.BarcodeContactInfo
            ? _fromContactInfo(value, b.rawValue)
            : draftFromCodeText(b.rawValue ?? '');
        if (draft != null && !draft.isEmpty) return draft;
      }
      return null;
    } finally {
      await scanner.close();
      if (await file.exists()) await file.delete();
    }
  }

  static BusinessCardDraft? _fromContactInfo(
    mlkit.BarcodeContactInfo c,
    String? raw,
  ) {
    // The raw text keeps fields ML Kit drops (department, labels).
    final fromText = raw == null ? null : draftFromCodeText(raw);
    if (fromText != null) return fromText;
    String? s(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
    final full =
        s(c.formattedName) ??
        s([c.firstName, c.lastName].whereType<String>().join(' '));
    return BusinessCardDraft(
      source: DraftSource.machineReadable,
      fullName: full,
      familyName: s(c.lastName),
      givenName: s(c.firstName),
      organization: s(c.organizationName),
      jobTitle: s(c.jobTitle),
      phones: [
        for (final ph in c.phoneNumbers)
          if (s(ph.number) != null)
            CardPhone(ph.number!.trim(), switch (ph.type) {
              mlkit.BarcodePhoneType.mobile => CardPhoneKind.mobile,
              mlkit.BarcodePhoneType.work => CardPhoneKind.work,
              mlkit.BarcodePhoneType.fax => CardPhoneKind.fax,
              _ => CardPhoneKind.other,
            }),
      ],
      emails: [
        for (final e in c.emails)
          if (s(e.address) != null) e.address!.trim(),
      ],
      website: c.urls.isEmpty ? null : s(c.urls.first),
      address: c.addresses.isEmpty
          ? null
          : s(c.addresses.first.addressLines.join(', ')),
      rawText: raw,
    );
  }
}

String _unescape(String v) => v
    .replaceAll(r'\n', '\n')
    .replaceAll(r'\N', '\n')
    .replaceAll(r'\,', ',')
    .replaceAll(r'\;', ';')
    .replaceAll(r'\:', ':')
    .replaceAll(r'\\', r'\');

/// Splits on [sep] not preceded by a backslash.
List<String> _splitUnescaped(String s, String sep) {
  final out = <String>[];
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (ch == r'\' && i + 1 < s.length) {
      buf
        ..write(ch)
        ..write(s[i + 1]);
      i++;
    } else if (ch == sep) {
      out.add(buf.toString());
      buf.clear();
    } else {
      buf.write(ch);
    }
  }
  out.add(buf.toString());
  return out;
}

String? _nz(String? v) => v == null || v.trim().isEmpty ? null : v.trim();

/// A contact code's text (vCard or MECARD) as a draft; null for other text.
BusinessCardDraft? draftFromCodeText(String text) {
  final t = text.trim();
  if (t.toUpperCase().startsWith('BEGIN:VCARD')) return _fromVCard(t);
  if (t.toUpperCase().startsWith('MECARD:')) return _fromMeCard(t.substring(7));
  return null;
}

BusinessCardDraft _fromVCard(String text) {
  // Unfold continuation lines (RFC 6350 §3.2).
  final unfolded = text.replaceAll(RegExp(r'\r?\n[ \t]'), '');
  String? full, family, given, org, dept, title, url, address;
  final phones = <CardPhone>[];
  final emails = <String>[];
  for (final line in unfolded.split(RegExp(r'\r?\n'))) {
    final colon = line.indexOf(':');
    if (colon <= 0) continue;
    final head = line.substring(0, colon).toUpperCase();
    final value = line.substring(colon + 1);
    final key = head.split(';').first.split('.').last;
    final params = head.split(';').skip(1).join(';');
    switch (key) {
      case 'FN':
        full ??= _nz(_unescape(value));
      case 'N':
        final parts = _splitUnescaped(value, ';').map(_unescape).toList();
        family ??= _nz(parts.isNotEmpty ? parts[0] : null);
        given ??= _nz(parts.length > 1 ? parts[1] : null);
      case 'ORG':
        final parts = _splitUnescaped(value, ';').map(_unescape).toList();
        org ??= _nz(parts.first);
        dept ??= _nz(parts.length > 1 ? parts[1] : null);
      case 'TITLE':
        title ??= _nz(_unescape(value));
      case 'TEL':
        final n = _nz(_unescape(value).replaceFirst(RegExp('^tel:'), ''));
        if (n == null) break;
        final kind = params.contains('CELL')
            ? CardPhoneKind.mobile
            : params.contains('FAX')
            ? CardPhoneKind.fax
            : params.contains('WORK')
            ? CardPhoneKind.work
            : CardPhoneKind.other;
        phones.add(CardPhone(n, kind));
      case 'EMAIL':
        final e = _nz(_unescape(value));
        if (e != null) emails.add(e);
      case 'URL':
        url ??= _nz(_unescape(value));
      case 'ADR':
        final parts = _splitUnescaped(
          value,
          ';',
        ).map(_unescape).map((s) => s.trim()).where((s) => s.isNotEmpty);
        address ??= _nz(parts.join(', '));
    }
  }
  full ??= _nz([given, family].whereType<String>().join(' '));
  return BusinessCardDraft(
    source: DraftSource.machineReadable,
    fullName: full,
    familyName: family,
    givenName: given,
    organization: org,
    department: dept,
    jobTitle: title,
    phones: phones,
    emails: emails,
    website: url,
    address: address,
    rawText: text,
  );
}

BusinessCardDraft _fromMeCard(String body) {
  String? family, given, org, title, url, address;
  final phones = <CardPhone>[];
  final emails = <String>[];
  for (final field in _splitUnescaped(body, ';')) {
    final colon = field.indexOf(':');
    if (colon <= 0) continue;
    final key = field.substring(0, colon).toUpperCase();
    final value = _unescape(field.substring(colon + 1));
    switch (key) {
      case 'N':
        final parts = value.split(',');
        family ??= _nz(parts.first);
        given ??= _nz(parts.length > 1 ? parts[1] : null);
      case 'TEL':
        final n = _nz(value);
        if (n != null) phones.add(CardPhone(n));
      case 'EMAIL':
        final e = _nz(value);
        if (e != null) emails.add(e);
      case 'URL':
        url ??= _nz(value);
      case 'ADR':
        address ??= _nz(value);
      case 'ORG':
        org ??= _nz(value);
      case 'TITLE':
        title ??= _nz(value);
    }
  }
  return BusinessCardDraft(
    source: DraftSource.machineReadable,
    fullName: _nz([given, family].whereType<String>().join(' ')),
    familyName: family,
    givenName: given,
    organization: org,
    jobTitle: title,
    phones: phones,
    emails: emails,
    website: url,
    address: address,
    rawText: 'MECARD:$body',
  );
}
