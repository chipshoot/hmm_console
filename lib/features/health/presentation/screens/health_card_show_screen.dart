import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../id_card/presentation/id_card_show_screen.dart';
import '../../domain/health_card.dart';

/// The health card full screen, on the shared ID card viewer: pinch to zoom,
/// tap to flip when both sides have a photo.
class HealthCardShowScreen extends StatelessWidget {
  const HealthCardShowScreen({
    super.key,
    required this.card,
    this.showBackFirst = false,
  });

  final HealthCard card;

  /// Opening from the Back photo lands on the back.
  final bool showBackFirst;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = card;
    return IdCardShowScreen(
      keyPrefix: 'health-card',
      title: l.healthCardTitle,
      frontLabel: l.healthCardFront,
      backLabel: l.healthCardBack,
      noPhotoLabel: l.healthCardNoPhoto,
      front: c.frontImage,
      back: c.backImage,
      showBackFirst: showBackFirst,
      helpId: HelpId.healthCardShow,
      lines: [
        if ((c.number ?? '').isNotEmpty)
          [
            c.number!,
            if ((c.versionCode ?? '').isNotEmpty) c.versionCode!,
          ].join('  '),
        if (c.expiryDate != null)
          l.healthCardExpires(DateFormat.yMMMd().format(c.expiryDate!)),
      ],
    );
  }
}
