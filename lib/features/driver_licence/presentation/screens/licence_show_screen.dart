import 'package:flutter/material.dart';

import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../id_card/presentation/id_card_show_screen.dart';
import '../../domain/driver_licence.dart';

/// Full-screen licence, for showing to someone who asked to see it. Built on
/// the shared ID card viewer: pinch to zoom, tap to flip when both sides
/// have a photo, the number and expiry readable as text.
///
/// Deliberately NOT doing brightness or wakelock control: both need new
/// platform plugins (`screen_brightness`, `wakelock_plus`).
class LicenceShowScreen extends StatelessWidget {
  const LicenceShowScreen({
    super.key,
    required this.licence,
    this.showBackFirst = false,
  });

  final DriverLicence licence;

  /// Opening from the BACK slot lands on the back.
  final bool showBackFirst;

  String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = licence;
    return IdCardShowScreen(
      keyPrefix: 'licence',
      title: l.licenceTitle,
      frontLabel: l.licenceFront,
      backLabel: l.licenceBack,
      noPhotoLabel: l.licenceNoImages,
      front: c.frontImage,
      back: c.backImage,
      showBackFirst: showBackFirst,
      helpId: HelpId.licenceShow,
      lines: [
        if ((c.number ?? '').isNotEmpty) c.number!,
        if (c.expiryDate != null) '${l.licenceExpires}: ${_day(c.expiryDate!)}',
      ],
    );
  }
}
