import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_providers.dart';
import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/widgets/attachment_image.dart';
import '../../../core/data/vault/vault_session.dart';
import '../../../core/help/help_button.dart';
import '../../../core/help/help_registry.dart';
import '../../driver_licence/presentation/widgets/vault_locked_notice.dart';

/// An ID card full screen: pinch to zoom, tap to flip when both sides have a
/// photo. [lines] are shown under the side label, the first in bold.
class IdCardShowScreen extends ConsumerStatefulWidget {
  const IdCardShowScreen({
    super.key,
    required this.keyPrefix,
    required this.title,
    required this.frontLabel,
    required this.backLabel,
    required this.noPhotoLabel,
    this.front,
    this.back,
    this.showBackFirst = false,
    this.lines = const [],
    this.helpId,
  });

  final String keyPrefix;
  final String title;
  final String frontLabel;
  final String backLabel;
  final String noPhotoLabel;
  final VaultRef? front;
  final VaultRef? back;

  /// Opening from the Back photo lands on the back.
  final bool showBackFirst;
  final List<String> lines;
  final HelpId? helpId;

  @override
  ConsumerState<IdCardShowScreen> createState() => _IdCardShowScreenState();
}

class _IdCardShowScreenState extends ConsumerState<IdCardShowScreen> {
  late bool _front = !widget.showBackFirst;

  @override
  void initState() {
    super.initState();
    // Resolve the real vault state; it starts at "locked" until refreshed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(vaultSessionProvider.notifier).refresh();
    });
  }

  bool get _canFlip => widget.front != null && widget.back != null;

  VaultRef? get _current =>
      _front ? (widget.front ?? widget.back) : (widget.back ?? widget.front);

  @override
  Widget build(BuildContext context) {
    final p = widget.keyPrefix;
    final resolver = ref.watch(attachmentResolverProvider).value;
    final vault = ref.watch(vaultSessionProvider);
    final current = _current;
    // Which side is on screen, even when only one side has a photo.
    final showingFront = current != null && current == widget.front;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title),
        actions: [
          if (widget.helpId != null) HelpButton(helpId: widget.helpId!),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: current == null
                  ? Center(
                      child: Text(
                        widget.noPhotoLabel,
                        key: Key('$p-show-no-photo'),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    )
                  : vault != VaultStatus.unlocked
                  ? Center(
                      child: VaultLockedNotice(status: vault, onDark: true),
                    )
                  : GestureDetector(
                      key: Key('$p-show-image'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _canFlip
                          ? () => setState(() => _front = !_front)
                          : null,
                      child: resolver == null
                          ? Center(
                              key: Key('$p-show-loading'),
                              child: const CircularProgressIndicator.adaptive(),
                            )
                          // contain: a landscape card in a portrait screen
                          // must not be cropped; zoom for the small print.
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
                                errorPlaceholder: Center(
                                  key: Key('$p-show-failed'),
                                  child: const Icon(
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
                  // Only when there is another side to flip to.
                  if (current != null && _canFlip)
                    Text(
                      showingFront ? widget.frontLabel : widget.backLabel,
                      key: Key('$p-show-side'),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  for (var i = 0; i < widget.lines.length; i++)
                    Text(
                      widget.lines[i],
                      key: Key('$p-show-line-$i'),
                      style: i == 0
                          ? const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            )
                          : const TextStyle(color: Colors.white70),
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
