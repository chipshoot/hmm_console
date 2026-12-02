import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../contacts/domain/contact_duplicates.dart';
import '../../contacts/domain/entities/contact.dart';
import '../domain/calendar_event.dart';

/// Maps search for [text]: Apple Maps on iOS/macOS, a `geo:` link (any maps
/// app) elsewhere. The whole text is encoded, so `#` and `&` stay in it.
Uri mapsUri(String text, TargetPlatform platform) {
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    return Uri.https('maps.apple.com', '/', {'q': text});
  }
  return Uri.parse('geo:0,0?q=${Uri.encodeComponent(text)}');
}

/// [phone] with only the characters a dialer uses, up to any extension
/// ("ext. 2", "x12", ", 3"), which would otherwise be dialled as part of the
/// number; null when nothing is left.
String? _dialable(String? phone) {
  final main = (phone ?? '').split(
    RegExp(r'ext|x|,|;', caseSensitive: false),
  )[0];
  final d = main.replaceAll(RegExp(r'[^0-9+*#]'), '');
  return d.isEmpty ? null : d;
}

/// `tel:` link for [phone]; null when it has nothing to dial.
Uri? telUri(String? phone) {
  final d = _dialable(phone);
  return d == null ? null : Uri(scheme: 'tel', path: d);
}

/// `sms:` link for [phone]; null when it has nothing to dial.
Uri? smsUri(String? phone) {
  final d = _dialable(phone);
  return d == null ? null : Uri(scheme: 'sms', path: d);
}

/// [c] as shown now: a linked contact that still exists gives its current
/// name and first phone (the stored phone when it has none); otherwise the
/// copy stored on the event.
///
/// [aliases] (see `contactMergeAliasesProvider`) leads a link to a contact
/// merged into another on to the one kept.
AppointmentContact resolveAppointmentContact(
  AppointmentContact c,
  List<Contact>? contacts, {
  Map<String, String> aliases = const {},
}) {
  final stored = c.contactId;
  if (stored == null || contacts == null) return c;
  final id = followMerges(stored, aliases);
  for (final found in contacts) {
    if (found.id != id) continue;
    return c.copyWith(
      name: found.displayName,
      phone: found.phones.isEmpty ? c.phone : found.phones.first.number,
    );
  }
  return c;
}

/// Opens a link in another app; false (or a throw) when nothing opened.
/// Overridden in tests. Never asks `canLaunchUrl` first: that needs declared
/// URL schemes and says nothing a launch attempt doesn't.
final appointmentLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (u) => launchUrl(u, mode: LaunchMode.externalApplication),
);
