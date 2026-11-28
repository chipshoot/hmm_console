import 'package:flutter/material.dart';

import '../../../l10n/gen/app_localizations.dart';

enum ScanSource { camera, photo, pdf }

/// The "take a photo / choose a photo / choose a PDF" sheet.
Future<ScanSource?> showScanSourceSheet(
  BuildContext context, {
  required bool pdfEnabled,
}) {
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<ScanSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(l.recordsTakePhoto),
            onTap: () => Navigator.pop(ctx, ScanSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.recordsChoosePhoto),
            onTap: () => Navigator.pop(ctx, ScanSource.photo),
          ),
          // PDFs need Hmm cloud AI or a provider whose engine reads PDFs;
          // on-device OCR handles images only.
          ListTile(
            enabled: pdfEnabled,
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(l.recordsChoosePdf),
            subtitle: pdfEnabled ? null : Text(l.recordsNeedsPdfProvider),
            onTap: pdfEnabled ? () => Navigator.pop(ctx, ScanSource.pdf) : null,
          ),
        ],
      ),
    ),
  );
}
