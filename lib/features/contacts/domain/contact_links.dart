import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'entities/contact.dart';

/// A contact's website as a link: `https://` is added when no `http(s)`
/// scheme was typed; null when blank.
Uri? websiteUri(String? text) {
  final t = (text ?? '').trim();
  if (t.isEmpty) return null;
  final hasScheme = RegExp(r'^https?://', caseSensitive: false).hasMatch(t);
  return Uri.tryParse(hasScheme ? t : 'https://$t');
}

/// Opens a link in another app; false (or a throw) when nothing opened.
/// Overridden in tests.
final contactLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (u) => launchUrl(u, mode: LaunchMode.externalApplication),
);

/// "Job title · Department, Company" with the empty parts left out; null
/// when all are empty.
String? contactWorkLine(Contact c) {
  String t(String? v) => (v ?? '').trim();
  final role = [t(c.jobTitle), t(c.department)].where((p) => p.isNotEmpty);
  final parts = [
    if (role.isNotEmpty) role.join(' · '),
    if (t(c.company).isNotEmpty) t(c.company),
  ];
  return parts.isEmpty ? null : parts.join(', ');
}
