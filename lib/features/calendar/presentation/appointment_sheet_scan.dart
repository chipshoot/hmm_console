import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../core/data/attachments/scanner/document_scanner.dart';
import '../../../core/llm/contract/contract.dart';
import '../../../core/llm/engines/engine_selector.dart';
import '../../../core/llm/engines/llm_engine_registry.dart';
import '../../../core/llm/llm_client.dart';
import '../../../core/llm/ui/llm_consent_sheet.dart';
import '../../../core/llm/ui/llm_error_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../doc_scan/data/appointments/llm_appointment_sheet_reader.dart';

import '../../doc_scan/domain/appointments/appointment_sheet_type.dart';
import '../../doc_scan/domain/scan_input.dart';
import '../../doc_scan/domain/scan_outcome.dart';
import '../../doc_scan/providers/doc_scan_providers.dart';
import '../domain/calendar_event.dart';
import '../states/event_edit_state.dart';

/// Where an appointment sheet comes from.
enum SheetSource { scanner, camera, library }

/// Asks where the sheet comes from: the document scanner (when there is
/// one), the camera, or the photo library (a letter saved from email or a
/// patient portal). Null when dismissed.
Future<SheetSource?> chooseSheetSource(
  BuildContext context, {
  required bool scanner,
}) {
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<SheetSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (scanner)
            ListTile(
              key: const Key('sheet-source-scanner'),
              leading: const Icon(Icons.document_scanner_outlined),
              title: Text(l.calendarSheetFromScanner),
              onTap: () => Navigator.of(ctx).pop(SheetSource.scanner),
            ),
          ListTile(
            key: const Key('sheet-source-camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.calendarSheetFromCamera),
            onTap: () => Navigator.of(ctx).pop(SheetSource.camera),
          ),
          ListTile(
            key: const Key('sheet-source-library'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.calendarSheetFromLibrary),
            onTap: () => Navigator.of(ctx).pop(SheetSource.library),
          ),
        ],
      ),
    ),
  );
}

/// One scanned sheet: what the phone read (null when nothing), and the page
/// itself, kept so the user can still choose Read with AI.
class SheetScan {
  const SheetScan({
    required this.draft,
    required this.bytes,
    required this.contentType,
  });
  final AppointmentSheetDraft? draft;
  final Uint8List bytes;
  final String contentType;
}

/// Gets an appointment sheet (scanner, camera or photo library) and reads it
/// on the phone. Null only when the user cancels. A provider so tests can
/// replace the camera and OCR.
final appointmentSheetScanProvider =
    Provider<Future<SheetScan?> Function(BuildContext context, WidgetRef ref)>(
      (_) => (context, ref) async {
        final scanner = ref.read(documentScannerProvider);
        final hasScanner = await scanner.isAvailable();
        if (!context.mounted) return null;
        final source = await chooseSheetSource(context, scanner: hasScanner);
        if (source == null) return null;
        PickedImageBytes? page;
        switch (source) {
          case SheetSource.scanner:
            final pages = await scanner.scan();
            page = pages.isEmpty ? null : pages.first;
          case SheetSource.camera:
            page = await ref
                .read(imageByteSourceProvider)
                .pick(AttachmentPickSource.camera);
          case SheetSource.library:
            page = await ref
                .read(imageByteSourceProvider)
                .pick(AttachmentPickSource.gallery);
        }
        if (page == null) return null;
        final contentType = page.contentType ?? 'image/jpeg';
        AppointmentSheetDraft? draft;
        try {
          final outcome = await ref
              .read(scanPipelineProvider)
              .run(
                const AppointmentSheetType(),
                ScanInput(
                  bytes: page.bytes,
                  contentType: contentType,
                  sensitive: true,
                ),
              );
          draft = switch (outcome) {
            ScanChecked<AppointmentSheetDraft>(:final draft) => draft,
            ScanUnchecked<AppointmentSheetDraft>(:final bestPartial) =>
              bestPartial,
            ScanEmpty<AppointmentSheetDraft>() => null,
          };
        } catch (e) {
          debugPrint('Appointment sheet OCR failed (${e.runtimeType})');
        }
        return SheetScan(
          draft: draft,
          bytes: page.bytes,
          contentType: contentType,
        );
      },
    );

/// What Read with AI produced: a draft, or a message to show.
class SheetAiResult {
  const SheetAiResult({this.draft, this.message});
  final AppointmentSheetDraft? draft;
  final String? message;
}

/// Reads [SheetScan.bytes] with the user's own AI provider (purpose
/// `appointments`), asking for consent the first time. Runs only when the
/// user taps Read with AI. A provider so tests can replace the AI.
final appointmentSheetAiProvider =
    Provider<
      Future<SheetAiResult> Function(
        BuildContext context,
        WidgetRef ref,
        SheetScan scan,
      )
    >(
      (_) => (context, ref, scan) async {
        final l = AppLocalizations.of(context);
        final reader = LlmAppointmentSheetReader(ref.read(llmClientProvider));
        for (var attempt = 0; attempt < 2; attempt++) {
          try {
            final d = await reader.read(scan.bytes, scan.contentType);
            return d == null
                ? SheetAiResult(message: l.calendarScanNothing)
                : SheetAiResult(draft: d);
          } on LlmConsentRequired {
            if (!context.mounted || attempt > 0) break;
            final engine = selectEngine(
              ref.read(llmEngineSettingsProvider),
              purpose: 'appointments',
            );
            if (engine == null) {
              return SheetAiResult(message: l.calendarScanAiNoProvider);
            }
            if (!await showLlmConsentSheet(context, engine)) {
              return const SheetAiResult();
            }
            if (!context.mounted) break;
          } on LlmKeyMissing {
            return SheetAiResult(message: l.calendarScanAiNoProvider);
          } on LlmException catch (e) {
            return SheetAiResult(message: llmErrorMessage(e, l));
          } catch (e) {
            debugPrint('Appointment sheet AI failed (${e.runtimeType})');
            return SheetAiResult(message: l.calendarScanNothing);
          }
        }
        return const SheetAiResult();
      },
    );

/// The form after Read with AI: [ai] fills [before] (the form as it was
/// before the scan), then what the phone read fills what is still empty —
/// except the place, where inside and phone, which the AI decides (the
/// phone may have taken the patient's own).
(EventForm, int) applyAiSheet(
  EventForm before,
  AppointmentSheetDraft ai,
  AppointmentSheetDraft? phone, {
  required bool isNew,
}) {
  final (withAi, n) = applyAppointmentSheet(before, ai, isNew: isNew);
  if (phone == null) return (withAi, n);
  final rest = AppointmentSheetDraft(
    start: ai.start == null ? phone.start : null,
    title: phone.title,
    doctor: phone.doctor,
    arriveEarlyMinutes: phone.arriveEarlyMinutes,
    mode: ai.mode == null ? phone.mode : null,
    meetingLink: phone.meetingLink,
    instructions: ai.instructions == null ? phone.instructions : null,
  );
  final (out, m) = applyAppointmentSheet(withAi, rest, isNew: isNew);
  return (out, n + m);
}

/// [f] with what [d] read filled into fields that are still empty, and how
/// many were filled. The date and time are taken only for a new event
/// ([isNew]); a date without a time keeps the form's time of day.
(EventForm, int) applyAppointmentSheet(
  EventForm f,
  AppointmentSheetDraft d, {
  required bool isNew,
}) {
  var out = f;
  var filled = 0;
  bool empty(String s) => s.trim().isEmpty;

  if (isNew && d.start != null) {
    final s = d.start!;
    final dateOnly = s.hour == 0 && s.minute == 0;
    final start = dateOnly
        ? DateTime(s.year, s.month, s.day, f.start.hour, f.start.minute)
        : s;
    out = out.copyWith(start: start, end: start.add(f.end.difference(f.start)));
    filled++;
  }
  if (empty(out.title) && d.title != null) {
    out = out.copyWith(title: d.title);
    filled++;
  }
  if (empty(out.contactName) && d.doctor != null) {
    out = out.copyWith(contactName: d.doctor, clearContactId: true);
    filled++;
  }
  if (empty(out.contactPhone) && d.phone != null) {
    out = out.copyWith(contactPhone: d.phone);
    filled++;
  }
  // The type comes first: it decides which place fields exist.
  if (d.mode != null &&
      out.mode == AppointmentMode.inPerson &&
      empty(out.locationText) &&
      empty(out.meetingLink)) {
    if (d.mode != AppointmentMode.inPerson) {
      out = out.copyWith(mode: d.mode);
      filled++;
    }
  }
  if (empty(out.locationText) && d.address != null) {
    out = out.copyWith(locationText: d.address);
    filled++;
  }
  if (empty(out.locationDetail) && d.whereInside != null) {
    out = out.copyWith(locationDetail: d.whereInside);
    filled++;
  }
  if (out.arriveEarlyMinutes == null && d.arriveEarlyMinutes != null) {
    out = out.copyWith(arriveEarlyMinutes: d.arriveEarlyMinutes);
    filled++;
  }
  if (empty(out.meetingLink) && d.meetingLink != null) {
    out = out.copyWith(meetingLink: d.meetingLink);
    filled++;
  }
  final instr = d.instructions?.trim();
  if (instr != null && instr.isNotEmpty && !out.notes.contains(instr)) {
    out = out.copyWith(
      notes: out.notes.trim().isEmpty ? instr : '${out.notes.trim()}\n$instr',
    );
    filled++;
  }
  return (out, filled);
}
