import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/attachment_providers.dart';
import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/widgets/attachment_image.dart';
import '../../../core/data/vault/vault_session.dart';

/// The front and back photos side by side, for a card's read view. A locked
/// vault shows a lock (the screen's own notice carries Unlock); a tap opens
/// that side via [onOpen] (true = front). A side with no photo isn't
/// tappable.
class IdCardPhotoThumbs extends ConsumerWidget {
  const IdCardPhotoThumbs({
    super.key,
    required this.keyPrefix,
    required this.frontLabel,
    required this.backLabel,
    required this.noPhotoLabel,
    this.front,
    this.back,
    required this.onOpen,
  });

  final String keyPrefix;
  final String frontLabel;
  final String backLabel;
  final String noPhotoLabel;
  final VaultRef? front;
  final VaultRef? back;
  final void Function(bool front) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      Expanded(child: _photo(context, ref, frontLabel, front, true)),
      const SizedBox(width: 12),
      Expanded(child: _photo(context, ref, backLabel, back, false)),
    ],
  );

  Widget _photo(
    BuildContext context,
    WidgetRef ref,
    String label,
    VaultRef? photo,
    bool isFront,
  ) {
    final cs = Theme.of(context).colorScheme;
    final vault = ref.watch(vaultSessionProvider);
    final resolver = ref.watch(attachmentResolverProvider).value;
    final Widget body;
    if (photo == null) {
      body = Center(
        child: Text(noPhotoLabel, style: TextStyle(color: cs.onSurfaceVariant)),
      );
    } else if (vault != VaultStatus.unlocked) {
      body = Center(
        child: Icon(Icons.lock_outline, color: cs.onSurfaceVariant),
      );
    } else if (resolver == null) {
      body = Container(color: cs.surfaceContainerHighest);
    } else {
      body = AttachmentImage(
        ref: photo,
        resolver: resolver,
        fit: BoxFit.contain,
        loadingPlaceholder: Container(color: cs.surfaceContainerHighest),
        errorPlaceholder: Center(
          child: Icon(Icons.broken_image_outlined, color: cs.onSurfaceVariant),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        InkWell(
          key: Key('$keyPrefix-view-${isFront ? 'front' : 'back'}'),
          borderRadius: BorderRadius.circular(8),
          onTap: photo == null ? null : () => onOpen(isFront),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: body,
          ),
        ),
      ],
    );
  }
}
