import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/attachments/attachment_providers.dart';
import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/widgets/attachment_image.dart';
import '../../../../core/data/vault/vault_session.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../driver_licence/presentation/widgets/vault_locked_notice.dart';
import '../../domain/health_card.dart';

/// The health card full screen, as the licence does: pinch to zoom, tap to
/// flip when both sides have a photo.
class HealthCardShowScreen extends ConsumerStatefulWidget {
  const HealthCardShowScreen({
    super.key,
    required this.card,
    this.showBackFirst = false,
  });

  final HealthCard card;

  /// Opening from the Back photo lands on the back.
  final bool showBackFirst;

  @override
  ConsumerState<HealthCardShowScreen> createState() =>
      _HealthCardShowScreenState();
}

class _HealthCardShowScreenState extends ConsumerState<HealthCardShowScreen> {
  late bool _front = !widget.showBackFirst;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(vaultSessionProvider.notifier).refresh();
    });
  }

  bool get _canFlip =>
      widget.card.frontImage != null && widget.card.backImage != null;

  VaultRef? get _current {
    final c = widget.card;
    return _front
        ? (c.frontImage ?? c.backImage)
        : (c.backImage ?? c.frontImage);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.card;
    final resolver = ref.watch(attachmentResolverProvider).value;
    final vault = ref.watch(vaultSessionProvider);
    final current = _current;
    // Which side is on screen, even when only one side has a photo.
    final showingFront = current != null && current == c.frontImage;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l.healthCardTitle),
        actions: const [HelpButton(helpId: HelpId.healthCardShow)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: current == null
                  ? Center(
                      child: Text(
                        l.healthCardNoPhoto,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    )
                  : vault != VaultStatus.unlocked
                  ? Center(
                      child: VaultLockedNotice(status: vault, onDark: true),
                    )
                  : GestureDetector(
                      key: const Key('health-card-show-image'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _canFlip
                          ? () => setState(() => _front = !_front)
                          : null,
                      child: resolver == null
                          ? const Center(
                              child: CircularProgressIndicator.adaptive(),
                            )
                          : InteractiveViewer(
                              minScale: 1,
                              maxScale: 5,
                              child: AttachmentImage(
                                key: ValueKey(current.path),
                                ref: current,
                                resolver: resolver,
                                fit: BoxFit.contain,
                                loadingPlaceholder: const Center(
                                  child: CircularProgressIndicator.adaptive(),
                                ),
                                errorPlaceholder: const Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.white54,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (current != null)
                    Text(
                      showingFront ? l.healthCardFront : l.healthCardBack,
                      key: const Key('health-card-show-side'),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  if ((c.number ?? '').isNotEmpty)
                    Text(
                      [
                        c.number!,
                        if ((c.versionCode ?? '').isNotEmpty) c.versionCode!,
                      ].join('  '),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  if (c.expiryDate != null)
                    Text(
                      l.healthCardExpires(
                        DateFormat.yMMMd().format(c.expiryDate!),
                      ),
                      style: const TextStyle(color: Colors.white70),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
