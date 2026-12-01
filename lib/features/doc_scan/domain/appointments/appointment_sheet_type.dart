import '../../../calendar/domain/calendar_event.dart';
import '../../data/appointments/appointment_sheet_parser.dart';
import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';

/// What the phone read from an appointment letter or sheet. Every field is
/// optional; the editor fills only what is still empty.
final class AppointmentSheetDraft implements DocDraft {
  const AppointmentSheetDraft({
    this.start,
    this.title,
    this.doctor,
    this.phone,
    this.address,
    this.whereInside,
    this.arriveEarlyMinutes,
    this.mode,
    this.meetingLink,
    this.instructions,
    this.rawText,
  });

  /// Local wall-clock date and time of the appointment.
  final DateTime? start;
  final String? title;
  final String? doctor;
  final String? phone;
  final String? address;
  final String? whereInside;
  final int? arriveEarlyMinutes;
  final AppointmentMode? mode;
  final String? meetingLink;

  /// Preparation lines (fasting, what to bring), one per line.
  final String? instructions;

  @override
  final String? rawText;

  @override
  DraftSource get draftSource => DraftSource.onDeviceParser;

  @override
  bool get isEmpty =>
      start == null &&
      title == null &&
      doctor == null &&
      phone == null &&
      address == null &&
      whereInside == null &&
      arriveEarlyMinutes == null &&
      mode == null &&
      meetingLink == null &&
      instructions == null;
}

/// An appointment letter or sheet: one page, read on the phone only, never by
/// AI (it is health information).
final class AppointmentSheetType
    implements DocumentType<AppointmentSheetDraft> {
  const AppointmentSheetType();

  @override
  String get id => 'appointmentSheet';

  @override
  PagePlan get pagePlan =>
      const PagePlan(minPages: 1, maxPages: 1, pageLabels: ['sheet']);

  @override
  bool get sensitiveImages => true;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.never;

  @override
  List<DocReader<AppointmentSheetDraft>> readers(ReadContext ctx) => const [
    AppointmentSheetParserReader(),
  ];

  @override
  CheckResult check(AppointmentSheetDraft d) => d.start != null
      ? const CheckResult.passed()
      : const CheckResult.failed(['noDate']);

  @override
  AppointmentSheetDraft merge(
    AppointmentSheetDraft primary,
    AppointmentSheetDraft fallback,
  ) => AppointmentSheetDraft(
    start: primary.start ?? fallback.start,
    title: primary.title ?? fallback.title,
    doctor: primary.doctor ?? fallback.doctor,
    phone: primary.phone ?? fallback.phone,
    address: primary.address ?? fallback.address,
    whereInside: primary.whereInside ?? fallback.whereInside,
    arriveEarlyMinutes:
        primary.arriveEarlyMinutes ?? fallback.arriveEarlyMinutes,
    mode: primary.mode ?? fallback.mode,
    meetingLink: primary.meetingLink ?? fallback.meetingLink,
    instructions: primary.instructions ?? fallback.instructions,
    rawText: primary.rawText ?? fallback.rawText,
  );
}
