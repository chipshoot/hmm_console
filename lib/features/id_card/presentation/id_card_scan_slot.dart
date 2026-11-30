import 'package:flutter/material.dart';

import '../../../core/data/attachments/attachment_ref.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/widgets/hmm_icon_button.dart';

/// One side of a card on an edit screen. A tap scans that side ([onScan]);
/// the bin removes its photo ([onRemove]). Shows the newly scanned image,
/// a lock for a saved (protected) photo, or an add-photo icon when empty.
class IdCardScanSlot extends StatelessWidget {
  const IdCardScanSlot({
    super.key,
    required this.keyPrefix,
    required this.front,
    required this.label,
    required this.removeTooltip,
    this.pending,
    this.saved,
    required this.busy,
    required this.onScan,
    required this.onRemove,
  });

  final String keyPrefix;
  final bool front;
  final String label;
  final String removeTooltip;
  final PickedImageBytes? pending;
  final VaultRef? saved;
  final bool busy;
  final VoidCallback onScan;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final side = front ? 'front' : 'back';
    final Widget body = pending != null
        ? Image.memory(pending!.bytes, fit: BoxFit.cover)
        : Center(
            child: Icon(
              saved != null ? Icons.lock_outline : Icons.add_a_photo_outlined,
              color: cs.onSurfaceVariant,
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
            if (pending != null || saved != null)
              HmmIconButton(
                key: Key('$keyPrefix-remove-$side'),
                icon: Icons.delete_outline,
                tooltip: removeTooltip,
                onPressed: onRemove,
              ),
          ],
        ),
        const SizedBox(height: 4),
        InkWell(
          key: Key('$keyPrefix-photo-$side'),
          onTap: busy ? null : onScan,
          child: Container(
            height: 100,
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
