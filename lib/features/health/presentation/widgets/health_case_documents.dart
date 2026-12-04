import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/attachments/attachment_providers.dart';
import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/resolver/attachment_resolver.dart';
import '../../../../core/data/attachments/widgets/attachment_image.dart';
import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../notes/data/models/hmm_note.dart';
import '../../../notes/states/attached_notes_state.dart';

/// One photo or file on one of a case's notes.
class CaseDocument {
  const CaseDocument({
    required this.note,
    required this.ref,
    required this.name,
    required this.isImage,
    required this.sensitive,
  });

  final HmmNote note;
  final AttachmentRef ref;
  final String name;
  final bool isImage;

  /// Behind Face ID / PIN: never drawn here, only on the note's own screen.
  final bool sensitive;
}

/// Every photo and file on [notes], newest note first (by the note's own
/// date, so editing an old note doesn't reorder), each note's primary image,
/// then images, then files.
List<CaseDocument> caseDocuments(List<HmmNote> notes) {
  final sorted = [...notes]
    ..sort((a, b) {
      final byDate = b.effectiveNoteDate.compareTo(a.effectiveNoteDate);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  CaseDocument doc(HmmNote n, AttachmentRef r) {
    final (name, type, sensitive) = switch (r) {
      VaultRef() => (r.originalName, r.contentType, r.sensitive),
      PhAssetRef() => (r.originalName, r.contentType, false),
      CloudFileRef() => (r.originalName, r.contentType, false),
    };
    final isImage = type.startsWith('image/');
    return CaseDocument(
      note: n,
      ref: r,
      name: name == null || name.trim().isEmpty
          ? (isImage ? 'image' : 'file')
          : name,
      isImage: isImage,
      sensitive: sensitive,
    );
  }

  return [
    for (final n in sorted) ...[
      if (n.effectiveAttachments.primaryImage case final p?) doc(n, p),
      for (final r in n.effectiveAttachments.images) doc(n, r),
      for (final r in n.effectiveAttachments.files) doc(n, r),
    ],
  ];
}

/// The case's documents: photos and PDFs from its notes. A tap opens the
/// note, which handles Face ID / PIN and full viewing.
class HealthCaseDocuments extends ConsumerWidget {
  const HealthCaseDocuments({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final notes = ref.watch(attachedNotesProvider(caseId)).value ?? const [];
    final docs = caseDocuments(notes);
    final resolver = ref.watch(attachmentResolverProvider).value;
    final theme = Theme.of(context);
    return Column(
      key: const Key('health-case-documents'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(
            children: [
              const Icon(Icons.folder_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                l.healthCaseDocumentsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
        if (docs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l.healthCaseDocumentsEmpty,
              key: const Key('health-case-documents-empty'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        // Tiles, not rows: a row per photo read as a copy of its note, which
        // is already listed under Notes.
        if (docs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, d) in docs.indexed)
                  _tile(context, i, d, resolver, l),
              ],
            ),
          ),
      ],
    );
  }

  static const _tileSize = 88.0;

  Widget _tile(
    BuildContext context,
    int i,
    CaseDocument d,
    IAttachmentResolver? resolver,
    AppLocalizations l,
  ) {
    // Photos carry only the picker's file name, so the label names the note
    // instead; files keep their own name.
    final label = d.isImage ? d.note.subject : '${d.name}, ${d.note.subject}';
    return Semantics(
      key: Key('health-case-doc-$i'),
      button: true,
      label: label,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: _tileSize,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _thumb(context, d, resolver, l),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => context.push('/notes/${d.note.id}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(
    BuildContext context,
    CaseDocument d,
    IAttachmentResolver? resolver,
    AppLocalizations l,
  ) {
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget icon(IconData data, {Key? key, String? label}) => ColoredBox(
      color: bg,
      child: Center(
        child: Icon(data, key: key, semanticLabel: label),
      ),
    );
    if (d.sensitive) {
      return icon(
        adaptiveIcon(
          context,
          material: Icons.lock_outline,
          apple: CupertinoIcons.lock,
        ),
        key: const Key('health-case-doc-lock'),
        label: l.healthCaseDocumentLocked,
      );
    }
    if (!d.isImage) {
      return ColoredBox(
        color: bg,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                adaptiveIcon(
                  context,
                  material: Icons.picture_as_pdf_outlined,
                  apple: CupertinoIcons.doc_text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                d.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      );
    }
    if (resolver == null) return icon(Icons.image_outlined);
    return AttachmentImage(
      ref: d.ref,
      resolver: resolver,
      fit: BoxFit.cover,
      errorPlaceholder: icon(Icons.image_outlined),
    );
  }
}
