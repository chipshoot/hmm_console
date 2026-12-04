import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import 'help_models.dart';

export 'help_models.dart';

/// Every screen that has a "?" help sheet. Adding a value without a case in
/// [helpFor] does not compile.
enum HelpId {
  automobileHub,
  vehicleNotes,
  insurancePolicies,
  insurancePolicyForm,
  healthCard,
  healthCardEdit,
  healthCardShow,
  licence,
  licenceShow,
  licenceEdit,
  healthHub,
  healthNotes,
  healthLogsEdit,
  healthCases,
  healthAppointments,
  healthCase,
  healthCaseEdit,
  calendar,
  calendarEvent,
  calendarEventEdit,
  calendarReminders,
  calendarHolidays,
  calendarMyHolidays,
  contacts,
  contactDuplicates,
  contactMerge,
  contactDetail,
  contactEdit,
  cheatsheetWallet,
  cheatsheetDetail,
  cheatsheetDesigner,
  noteDetail,
  notesList,
  notesRecentlyDeleted,
  manageTags,
  videoStorage,
  scanProfiles,
  aiProviders,
  activity,
  activityEdit,
  glucose,
  glucoseEdit,
  glucoseRange,
  glucoseTrends,
  glucoseReport,
  homeScreenSettings,
}

ScreenHelp helpFor(HelpId id, AppLocalizations l) => switch (id) {
  HelpId.glucose => ScreenHelp(
    title: l.helpGlucoseTitle,
    summary: l.helpGlucoseSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpGlucoseAddTitle,
        body: l.helpGlucoseAddBody,
      ),
      // Import from Apple Health exists on iOS only.
      if (defaultTargetPlatform == TargetPlatform.iOS)
        HelpEntry(
          icon: Icons.sync,
          title: l.helpGlucoseImportTitle,
          body: l.helpGlucoseImportBody,
        ),
      HelpEntry(
        icon: Icons.show_chart,
        title: l.helpGlucoseTrendsOpenTitle,
        body: l.helpGlucoseTrendsOpenBody,
      ),
      HelpEntry(
        icon: Icons.description_outlined,
        title: l.helpGlucoseReportOpenTitle,
        body: l.helpGlucoseReportOpenBody,
      ),
      HelpEntry(
        icon: Icons.summarize_outlined,
        title: l.helpGlucoseSummaryTitle,
        body: l.helpGlucoseSummaryBody,
      ),
      HelpEntry(
        icon: Icons.track_changes,
        title: l.helpGlucoseRangeTitle,
        body: l.helpGlucoseRangeBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpGlucoseDeleteTitle,
        body: l.helpGlucoseDeleteBody,
      ),
    ],
  ),
  HelpId.glucoseTrends => ScreenHelp(
    title: l.helpGlucoseTrendsTitle,
    summary: l.helpGlucoseTrendsSummary,
    entries: [
      HelpEntry(
        icon: Icons.date_range,
        title: l.helpGlucoseTrendsPeriodTitle,
        body: l.helpGlucoseTrendsPeriodBody,
      ),
      HelpEntry(
        icon: Icons.show_chart,
        title: l.helpGlucoseTrendsChartTitle,
        body: l.helpGlucoseTrendsChartBody,
      ),
      HelpEntry(
        icon: Icons.summarize_outlined,
        title: l.helpGlucoseTrendsStatsTitle,
        body: l.helpGlucoseTrendsStatsBody,
      ),
    ],
  ),
  HelpId.glucoseReport => ScreenHelp(
    title: l.helpGlucoseReportTitle,
    summary: l.helpGlucoseReportSummary,
    entries: [
      HelpEntry(
        icon: Icons.date_range,
        title: l.helpGlucoseReportPeriodTitle,
        body: l.helpGlucoseReportPeriodBody,
      ),
      HelpEntry(
        icon: Icons.translate,
        title: l.helpGlucoseReportLanguageTitle,
        body: l.helpGlucoseReportLanguageBody,
      ),
      HelpEntry(
        icon: Icons.description_outlined,
        title: l.helpGlucoseReportDocumentTitle,
        body: l.helpGlucoseReportDocumentBody,
      ),
    ],
  ),
  HelpId.glucoseEdit => ScreenHelp(
    title: l.helpGlucoseEditTitle,
    summary: l.helpGlucoseEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.bloodtype_outlined,
        title: l.helpGlucoseEditValueTitle,
        body: l.helpGlucoseEditValueBody,
      ),
      HelpEntry(
        icon: Icons.schedule,
        title: l.helpGlucoseEditTimeTitle,
        body: l.helpGlucoseEditTimeBody,
      ),
      HelpEntry(
        icon: Icons.label_outline,
        title: l.helpGlucoseEditTagTitle,
        body: l.helpGlucoseEditTagBody,
      ),
    ],
  ),
  HelpId.glucoseRange => ScreenHelp(
    title: l.helpGlucoseRangeTitle,
    summary: l.helpGlucoseRangeSummary,
    entries: [
      HelpEntry(
        icon: Icons.track_changes,
        title: l.helpGlucoseRangeLowHighTitle,
        body: l.helpGlucoseRangeLowHighBody,
      ),
      HelpEntry(
        icon: Icons.straighten,
        title: l.helpGlucoseRangeUnitTitle,
        body: l.helpGlucoseRangeUnitBody,
      ),
      // The switch exists on iOS only.
      if (defaultTargetPlatform == TargetPlatform.iOS)
        HelpEntry(
          icon: Icons.favorite_border,
          title: l.helpGlucoseRangeImportTitle,
          body: l.helpGlucoseRangeImportBody,
        ),
    ],
  ),
  HelpId.activity => ScreenHelp(
    title: l.helpActivityTitle,
    summary: l.helpActivitySummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpActivityAddTitle,
        body: l.helpActivityAddBody,
      ),
      HelpEntry(
        icon: Icons.filter_list,
        title: l.helpActivityFilterTitle,
        body: l.helpActivityFilterBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpActivityDeleteTitle,
        body: l.helpActivityDeleteBody,
      ),
    ],
  ),
  HelpId.activityEdit => ScreenHelp(
    title: l.helpActivityEditTitle,
    summary: l.helpActivityEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.directions_walk,
        title: l.helpActivityEditKindTitle,
        body: l.helpActivityEditKindBody,
      ),
      HelpEntry(
        icon: Icons.timer_outlined,
        title: l.helpActivityEditDurationTitle,
        body: l.helpActivityEditDurationBody,
      ),
      HelpEntry(
        icon: Icons.schedule,
        title: l.helpActivityEditEndedTitle,
        body: l.helpActivityEditEndedBody,
      ),
      HelpEntry(
        icon: Icons.link,
        title: l.helpActivityEditLinkTitle,
        body: l.helpActivityEditLinkBody,
      ),
      HelpEntry(
        icon: Icons.event_available,
        title: l.helpActivityEditPlannedTitle,
        body: l.helpActivityEditPlannedBody,
      ),
    ],
  ),
  HelpId.automobileHub => ScreenHelp(
    title: l.helpAutomobileHubTitle,
    summary: l.helpAutomobileHubSummary,
    entries: [
      HelpEntry(
        icon: Icons.badge_outlined,
        title: l.helpAutomobileHubLicenceTitle,
        body: l.helpAutomobileHubLicenceBody,
      ),
      HelpEntry(
        icon: Icons.directions_car,
        title: l.helpAutomobileHubVehicleTitle,
        body: l.helpAutomobileHubVehicleBody,
      ),
      HelpEntry(
        icon: Icons.sticky_note_2_outlined,
        title: l.helpAutomobileHubNotesTitle,
        body: l.helpAutomobileHubNotesBody,
      ),
      HelpEntry(
        icon: Icons.local_gas_station_outlined,
        title: l.helpAutomobileHubFuelTitle,
        body: l.helpAutomobileHubFuelBody,
      ),
      HelpEntry(
        icon: Icons.settings,
        title: l.helpAutomobileHubManageTitle,
        body: l.helpAutomobileHubManageBody,
      ),
    ],
  ),
  HelpId.vehicleNotes => ScreenHelp(
    title: l.helpVehicleNotesTitle,
    summary: l.helpVehicleNotesSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpVehicleNotesNewTitle,
        body: l.helpVehicleNotesNewBody,
      ),
      HelpEntry(
        icon: Icons.attach_file,
        title: l.helpVehicleNotesAttachTitle,
        body: l.helpVehicleNotesAttachBody,
      ),
      HelpEntry(
        icon: Icons.link_off,
        title: l.helpVehicleNotesDetachTitle,
        body: l.helpVehicleNotesDetachBody,
      ),
      HelpEntry(
        icon: Icons.touch_app_outlined,
        title: l.helpVehicleNotesOpenTitle,
        body: l.helpVehicleNotesOpenBody,
      ),
    ],
  ),
  HelpId.insurancePolicies => ScreenHelp(
    title: l.helpInsurancePoliciesTitle,
    summary: l.helpInsurancePoliciesSummary,
    entries: [
      HelpEntry(
        icon: Icons.autorenew,
        title: l.helpInsurancePoliciesRenewTitle,
        body: l.helpInsurancePoliciesRenewBody,
      ),
      HelpEntry(
        icon: Icons.history,
        title: l.helpInsurancePoliciesPreviousTitle,
        body: l.helpInsurancePoliciesPreviousBody,
      ),
    ],
  ),
  HelpId.insurancePolicyForm => ScreenHelp(
    title: l.helpInsurancePolicyFormTitle,
    summary: l.helpInsurancePolicyFormSummary,
    entries: [
      HelpEntry(
        icon: Icons.autorenew,
        title: l.helpInsurancePolicyFormRenewTitle,
        body: l.helpInsurancePolicyFormRenewBody,
      ),
      HelpEntry(
        icon: Icons.document_scanner_outlined,
        title: l.helpInsurancePolicyFormScanTitle,
        body: l.helpInsurancePolicyFormScanBody,
      ),
      HelpEntry(
        icon: Icons.photo_outlined,
        title: l.helpInsurancePolicyFormKeepTitle,
        body: l.helpInsurancePolicyFormKeepBody,
      ),
      HelpEntry(
        icon: Icons.warning_amber_outlined,
        title: l.helpInsurancePolicyFormVinTitle,
        body: l.helpInsurancePolicyFormVinBody,
      ),
    ],
  ),
  HelpId.healthHub => ScreenHelp(
    title: l.helpHealthHubTitle,
    summary: l.helpHealthHubSummary,
    entries: [
      HelpEntry(
        icon: Icons.badge_outlined,
        title: l.helpHealthHubCardTitle,
        body: l.helpHealthHubCardBody,
      ),
      HelpEntry(
        icon: Icons.grid_view,
        title: l.helpHealthHubLogsTitle,
        body: l.helpHealthHubLogsBody,
      ),
      HelpEntry(
        icon: Icons.medical_services_outlined,
        title: l.helpHealthHubProvidersTitle,
        body: l.helpHealthHubProvidersBody,
      ),
      HelpEntry(
        icon: Icons.event,
        title: l.helpHealthHubAppointmentsTitle,
        body: l.helpHealthHubAppointmentsBody,
      ),
      HelpEntry(
        icon: Icons.folder_outlined,
        title: l.helpHealthHubCasesTitle,
        body: l.helpHealthHubCasesBody,
      ),
    ],
  ),
  HelpId.healthAppointments => ScreenHelp(
    title: l.helpHealthAppointmentsTitle,
    summary: l.helpHealthAppointmentsSummary,
    entries: [
      HelpEntry(
        icon: Icons.event,
        title: l.helpHealthAppointmentsWhichTitle,
        body: l.helpHealthAppointmentsWhichBody,
      ),
      HelpEntry(
        icon: Icons.add,
        title: l.helpHealthAppointmentsNewTitle,
        body: l.helpHealthAppointmentsNewBody,
      ),
    ],
  ),
  HelpId.healthCases => ScreenHelp(
    title: l.helpHealthCasesTitle,
    summary: l.helpHealthCasesSummary,
    entries: [
      HelpEntry(
        icon: Icons.search,
        title: l.helpHealthCasesFindTitle,
        body: l.helpHealthCasesFindBody,
      ),
      HelpEntry(
        icon: Icons.add,
        title: l.helpHealthCasesNewTitle,
        body: l.helpHealthCasesNewBody,
      ),
    ],
  ),
  HelpId.healthLogsEdit => ScreenHelp(
    title: l.helpHealthLogsEditTitle,
    summary: l.helpHealthLogsEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.toggle_on_outlined,
        title: l.helpHealthLogsEditSwitchTitle,
        body: l.helpHealthLogsEditSwitchBody,
      ),
      HelpEntry(
        icon: Icons.drag_handle,
        title: l.helpHealthLogsEditOrderTitle,
        body: l.helpHealthLogsEditOrderBody,
      ),
    ],
  ),
  HelpId.healthNotes => ScreenHelp(
    title: l.helpHealthNotesTitle,
    summary: l.helpHealthNotesSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpHealthNotesNewTitle,
        body: l.helpHealthNotesNewBody,
      ),
    ],
  ),
  HelpId.healthCase => ScreenHelp(
    title: l.helpHealthCaseTitle,
    summary: l.helpHealthCaseSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpHealthCaseNewNoteTitle,
        body: l.helpHealthCaseNewNoteBody,
      ),
      HelpEntry(
        icon: Icons.show_chart,
        title: l.helpHealthCaseReadingsTitle,
        body: l.helpHealthCaseReadingsBody,
      ),
      HelpEntry(
        icon: Icons.folder_outlined,
        title: l.helpHealthCaseDocumentsTitle,
        body: l.helpHealthCaseDocumentsBody,
      ),
      HelpEntry(
        icon: Icons.edit_outlined,
        title: l.helpHealthCaseEditTitle,
        body: l.helpHealthCaseEditBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpHealthCaseDeleteTitle,
        body: l.helpHealthCaseDeleteBody,
      ),
    ],
  ),
  HelpId.healthCaseEdit => ScreenHelp(
    title: l.helpHealthCaseFormTitle,
    summary: l.helpHealthCaseFormSummary,
    entries: [
      HelpEntry(
        icon: Icons.calendar_today_outlined,
        title: l.helpHealthCaseFormDateTitle,
        body: l.helpHealthCaseFormDateBody,
      ),
      HelpEntry(
        icon: Icons.notes,
        title: l.helpHealthCaseFormSummaryTitle,
        body: l.helpHealthCaseFormSummaryBody,
      ),
      HelpEntry(
        icon: Icons.medical_services_outlined,
        title: l.helpHealthCaseFormDoctorTitle,
        body: l.helpHealthCaseFormDoctorBody,
      ),
      HelpEntry(
        icon: Icons.date_range,
        title: l.helpHealthCaseFormPeriodTitle,
        body: l.helpHealthCaseFormPeriodBody,
      ),
      HelpEntry(
        icon: Icons.check_circle_outline,
        title: l.helpHealthCaseFormClosedTitle,
        body: l.helpHealthCaseFormClosedBody,
      ),
    ],
  ),
  HelpId.healthCard => ScreenHelp(
    title: l.helpHealthCardTitle,
    summary: l.helpHealthCardSummary,
    entries: [
      HelpEntry(
        icon: Icons.autorenew,
        title: l.helpHealthCardRenewTitle,
        body: l.helpHealthCardRenewBody,
      ),
      HelpEntry(
        icon: Icons.copy,
        title: l.helpHealthCardCopyTitle,
        body: l.helpHealthCardCopyBody,
      ),
      HelpEntry(
        icon: Icons.zoom_in,
        title: l.helpHealthCardPhotosTitle,
        body: l.helpHealthCardPhotosBody,
      ),
    ],
  ),
  HelpId.licence => ScreenHelp(
    title: l.helpLicenceTitle,
    summary: l.helpLicenceSummary,
    entries: [
      HelpEntry(
        icon: Icons.autorenew,
        title: l.helpLicenceRenewTitle,
        body: l.helpLicenceRenewBody,
      ),
      HelpEntry(
        icon: Icons.copy,
        title: l.helpLicenceCopyTitle,
        body: l.helpLicenceCopyBody,
      ),
      HelpEntry(
        icon: Icons.zoom_in,
        title: l.helpLicencePhotosTitle,
        body: l.helpLicencePhotosBody,
      ),
    ],
  ),
  HelpId.licenceEdit => ScreenHelp(
    title: l.helpLicenceEditTitle,
    summary: l.helpLicenceEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.document_scanner_outlined,
        title: l.helpLicenceEditScanTitle,
        body: l.helpLicenceEditScanBody,
      ),
      HelpEntry(
        icon: Icons.add_a_photo_outlined,
        title: l.helpLicenceEditPhotosTitle,
        body: l.helpLicenceEditPhotosBody,
      ),
    ],
  ),
  HelpId.licenceShow => ScreenHelp(
    title: l.helpLicenceShowTitle,
    summary: l.helpLicenceShowSummary,
    entries: [
      HelpEntry(
        icon: Icons.zoom_in,
        title: l.helpLicenceShowZoomTitle,
        body: l.helpLicenceShowZoomBody,
      ),
      HelpEntry(
        icon: Icons.flip,
        title: l.helpLicenceShowFlipTitle,
        body: l.helpLicenceShowFlipBody,
      ),
    ],
  ),
  HelpId.healthCardShow => ScreenHelp(
    title: l.helpHealthCardShowTitle,
    summary: l.helpHealthCardShowSummary,
    entries: [
      HelpEntry(
        icon: Icons.zoom_in,
        title: l.helpHealthCardShowZoomTitle,
        body: l.helpHealthCardShowZoomBody,
      ),
      HelpEntry(
        icon: Icons.flip,
        title: l.helpHealthCardShowFlipTitle,
        body: l.helpHealthCardShowFlipBody,
      ),
    ],
  ),
  HelpId.healthCardEdit => ScreenHelp(
    title: l.helpHealthCardEditTitle,
    summary: l.helpHealthCardEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.document_scanner_outlined,
        title: l.helpHealthCardEditScanTitle,
        body: l.helpHealthCardEditScanBody,
      ),
      HelpEntry(
        icon: Icons.add_a_photo_outlined,
        title: l.helpHealthCardEditPhotosTitle,
        body: l.helpHealthCardEditPhotosBody,
      ),
    ],
  ),
  HelpId.calendar => ScreenHelp(
    title: l.helpCalendarTitle,
    summary: l.helpCalendarSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpCalendarAddTitle,
        body: l.helpCalendarAddBody,
      ),
      HelpEntry(
        icon: Icons.calendar_month_outlined,
        title: l.helpCalendarMonthTitle,
        body: l.helpCalendarMonthBody,
      ),
      HelpEntry(
        icon: Icons.today,
        title: l.helpCalendarTodayTitle,
        body: l.helpCalendarTodayBody,
      ),
      HelpEntry(
        icon: Icons.swipe,
        title: l.helpCalendarSwipeTitle,
        body: l.helpCalendarSwipeBody,
      ),
      HelpEntry(
        icon: Icons.touch_app_outlined,
        title: l.helpCalendarHoldTitle,
        body: l.helpCalendarHoldBody,
      ),
      HelpEntry(
        icon: Icons.flag_outlined,
        title: l.helpCalendarHolidaysMarksTitle,
        body: l.helpCalendarHolidaysMarksBody,
      ),
    ],
  ),
  HelpId.calendarEvent => ScreenHelp(
    title: l.helpCalendarEventTitle,
    summary: l.helpCalendarEventSummary,
    entries: [
      HelpEntry(
        icon: Icons.video_call_outlined,
        title: l.helpCalendarEventJoinTitle,
        body: l.helpCalendarEventJoinBody,
      ),
      HelpEntry(
        icon: Icons.edit_outlined,
        title: l.helpCalendarEventEditTitle,
        body: l.helpCalendarEventEditBody,
      ),
      HelpEntry(
        icon: Icons.place_outlined,
        title: l.helpCalendarEventPlaceTitle,
        body: l.helpCalendarEventPlaceBody,
      ),
      HelpEntry(
        icon: Icons.person_outline,
        title: l.helpCalendarEventContactTitle,
        body: l.helpCalendarEventContactBody,
      ),
      HelpEntry(
        icon: Icons.check,
        title: l.helpCalendarEventDoneTitle,
        body: l.helpCalendarEventDoneBody,
      ),
      HelpEntry(
        icon: Icons.check_circle_outline,
        title: l.helpCalendarEventApproveTitle,
        body: l.helpCalendarEventApproveBody,
      ),
      HelpEntry(
        icon: Icons.more_vert,
        title: l.helpCalendarEventDeleteTitle,
        body: l.helpCalendarEventDeleteBody,
      ),
      HelpEntry(
        icon: Icons.link,
        title: l.helpCalendarEventLinkedTitle,
        body: l.helpCalendarEventLinkedBody,
      ),
      HelpEntry(
        icon: Icons.directions_run,
        title: l.helpCalendarEventLoggedTitle,
        body: l.helpCalendarEventLoggedBody,
      ),
    ],
  ),
  HelpId.calendarEventEdit => ScreenHelp(
    title: l.helpCalendarEventEditScreenTitle,
    summary: l.helpCalendarEventEditScreenSummary,
    entries: [
      HelpEntry(
        icon: Icons.document_scanner_outlined,
        title: l.helpCalendarEventEditScanTitle,
        body: l.helpCalendarEventEditScanBody,
      ),
      HelpEntry(
        icon: Icons.videocam_outlined,
        title: l.helpCalendarEventEditModeTitle,
        body: l.helpCalendarEventEditModeBody,
      ),
      HelpEntry(
        icon: Icons.folder_outlined,
        title: l.helpEventEditCaseTitle,
        body: l.helpEventEditCaseBody,
      ),
      HelpEntry(
        icon: Icons.category_outlined,
        title: l.helpCalendarEventEditKindTitle,
        body: l.helpCalendarEventEditKindBody,
      ),
      HelpEntry(
        icon: Icons.place_outlined,
        title: l.helpCalendarEventEditLocationTitle,
        body: l.helpCalendarEventEditLocationBody,
      ),
      HelpEntry(
        icon: Icons.person_outline,
        title: l.helpCalendarEventEditContactTitle,
        body: l.helpCalendarEventEditContactBody,
      ),
      HelpEntry(
        icon: Icons.wb_sunny_outlined,
        title: l.helpCalendarEventEditAllDayTitle,
        body: l.helpCalendarEventEditAllDayBody,
      ),
      HelpEntry(
        icon: Icons.schedule,
        title: l.helpCalendarEventEditTimeTitle,
        body: l.helpCalendarEventEditTimeBody,
      ),
      HelpEntry(
        icon: Icons.repeat,
        title: l.helpCalendarEventEditRepeatTitle,
        body: l.helpCalendarEventEditRepeatBody,
      ),
      HelpEntry(
        icon: Icons.add_alert_outlined,
        title: l.helpCalendarEventEditRemindersTitle,
        body: l.helpCalendarEventEditRemindersBody,
      ),
      HelpEntry(
        icon: Icons.notification_important_outlined,
        title: l.helpCalendarEventEditTimeSensitiveTitle,
        body: l.helpCalendarEventEditTimeSensitiveBody,
      ),
      HelpEntry(
        icon: Icons.link,
        title: l.helpCalendarEventEditLinkedTitle,
        body: l.helpCalendarEventEditLinkedBody,
      ),
    ],
  ),
  HelpId.calendarReminders => ScreenHelp(
    title: l.helpCalendarRemindersTitle,
    summary: l.helpCalendarRemindersSummary,
    entries: [
      HelpEntry(
        icon: Icons.touch_app_outlined,
        title: l.helpCalendarRemindersOpenTitle,
        body: l.helpCalendarRemindersOpenBody,
      ),
      HelpEntry(
        icon: Icons.notifications_outlined,
        title: l.helpCalendarRemindersBellTitle,
        body: l.helpCalendarRemindersBellBody,
      ),
    ],
  ),
  HelpId.calendarHolidays => ScreenHelp(
    title: l.helpCalendarHolidaysTitle,
    summary: l.helpCalendarHolidaysSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpCalendarHolidaysAddTitle,
        body: l.helpCalendarHolidaysAddBody,
      ),
      HelpEntry(
        icon: Icons.swipe,
        title: l.helpCalendarHolidaysRemoveTitle,
        body: l.helpCalendarHolidaysRemoveBody,
      ),
      HelpEntry(
        icon: Icons.edit_calendar_outlined,
        title: l.helpCalendarHolidaysMineTitle,
        body: l.helpCalendarHolidaysMineBody,
      ),
    ],
  ),
  HelpId.calendarMyHolidays => ScreenHelp(
    title: l.helpCalendarMyHolidaysTitle,
    summary: l.helpCalendarMyHolidaysSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpCalendarMyHolidaysAddTitle,
        body: l.helpCalendarMyHolidaysAddBody,
      ),
      HelpEntry(
        icon: Icons.visibility_outlined,
        title: l.helpCalendarMyHolidaysHiddenTitle,
        body: l.helpCalendarMyHolidaysHiddenBody,
      ),
    ],
  ),
  HelpId.contacts => ScreenHelp(
    title: l.helpContactsTitle,
    summary: l.helpContactsSummary,
    entries: [
      HelpEntry(
        icon: Icons.filter_list,
        title: l.helpContactsSidebarTitle,
        body: l.helpContactsSidebarBody,
      ),
      HelpEntry(
        icon: Icons.add,
        title: l.helpContactsAddTitle,
        body: l.helpContactsAddBody,
      ),
      HelpEntry(
        icon: Icons.search,
        title: l.helpContactsSearchTitle,
        body: l.helpContactsSearchBody,
      ),
      HelpEntry(
        icon: Icons.sort_by_alpha,
        title: l.helpContactsSortTitle,
        body: l.helpContactsSortBody,
      ),
      HelpEntry(
        icon: Icons.person_outline,
        title: l.helpContactsSelfTitle,
        body: l.helpContactsSelfBody,
      ),
      HelpEntry(
        icon: Icons.people_outline,
        title: l.helpContactsDuplicatesTitle,
        body: l.helpContactsDuplicatesBody,
      ),
    ],
  ),
  HelpId.contactDuplicates => ScreenHelp(
    title: l.helpContactDuplicatesTitle,
    summary: l.helpContactDuplicatesSummary,
    entries: [
      HelpEntry(
        icon: Icons.people_outline,
        title: l.helpContactDuplicatesReasonTitle,
        body: l.helpContactDuplicatesReasonBody,
      ),
    ],
  ),
  HelpId.contactMerge => ScreenHelp(
    title: l.helpContactMergeTitle,
    summary: l.helpContactMergeSummary,
    entries: [
      HelpEntry(
        icon: Icons.radio_button_checked,
        title: l.helpContactMergeKeepTitle,
        body: l.helpContactMergeKeepBody,
      ),
      HelpEntry(
        icon: Icons.radio_button_checked,
        title: l.helpContactMergePickTitle,
        body: l.helpContactMergePickBody,
      ),
      HelpEntry(
        icon: Icons.check_box_outlined,
        title: l.helpContactMergeItemsTitle,
        body: l.helpContactMergeItemsBody,
      ),
      HelpEntry(
        icon: Icons.call_split,
        title: l.helpContactMergeNotSameTitle,
        body: l.helpContactMergeNotSameBody,
      ),
    ],
  ),
  HelpId.contactDetail => ScreenHelp(
    title: l.helpContactDetailTitle,
    summary: l.helpContactDetailSummary,
    entries: [
      HelpEntry(
        icon: Icons.dashboard_customize_outlined,
        title: l.helpContactDetailHubsTitle,
        body: l.helpContactDetailHubsBody,
      ),
      HelpEntry(
        icon: Icons.event,
        title: l.helpContactDetailAppointmentTitle,
        body: l.helpContactDetailAppointmentBody,
      ),
      HelpEntry(
        icon: Icons.call,
        title: l.helpContactDetailCallTitle,
        body: l.helpContactDetailCallBody,
      ),
      HelpEntry(
        icon: Icons.map_outlined,
        title: l.helpContactDetailMapTitle,
        body: l.helpContactDetailMapBody,
      ),
      HelpEntry(
        icon: Icons.public,
        title: l.helpContactWebsiteTitle,
        body: l.helpContactWebsiteBody,
      ),
      HelpEntry(
        icon: Icons.edit_outlined,
        title: l.helpContactDetailEditTitle,
        body: l.helpContactDetailEditBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpContactDetailRemoveTitle,
        body: l.helpContactDetailRemoveBody,
      ),
      HelpEntry(
        icon: Icons.notifications_active,
        title: l.helpContactDetailRemindTitle,
        body: l.helpContactDetailRemindBody,
      ),
    ],
  ),
  HelpId.contactEdit => ScreenHelp(
    title: l.helpContactEditTitle,
    summary: l.helpContactEditSummary,
    entries: [
      HelpEntry(
        icon: Icons.sell_outlined,
        title: l.helpContactEditTagsTitle,
        body: l.helpContactEditTagsBody,
      ),
      HelpEntry(
        icon: Icons.add_a_photo_outlined,
        title: l.helpContactEditPhotoTitle,
        body: l.helpContactEditPhotoBody,
      ),
      HelpEntry(
        icon: Icons.document_scanner_outlined,
        title: l.helpContactEditScanTitle,
        body: l.helpContactEditScanBody,
      ),
      HelpEntry(
        icon: Icons.business_outlined,
        title: l.helpContactEditWorkTitle,
        body: l.helpContactEditWorkBody,
      ),
      HelpEntry(
        icon: Icons.person_outline,
        title: l.helpContactEditTypeTitle,
        body: l.helpContactEditTypeBody,
      ),
      HelpEntry(
        icon: Icons.translate,
        title: l.helpContactEditNameOptionsTitle,
        body: l.helpContactEditNameOptionsBody,
      ),
      HelpEntry(
        icon: Icons.language,
        title: l.helpContactEditEnglishNameTitle,
        body: l.helpContactEditEnglishNameBody,
      ),
      HelpEntry(
        icon: Icons.add,
        title: l.helpContactEditFieldsTitle,
        body: l.helpContactEditFieldsBody,
      ),
      HelpEntry(
        icon: Icons.public,
        title: l.helpContactEditAddressTitle,
        body: l.helpContactEditAddressBody,
      ),
      HelpEntry(
        icon: Icons.arrow_drop_down,
        title: l.helpContactEditRelationshipTitle,
        body: l.helpContactEditRelationshipBody,
      ),
      HelpEntry(
        icon: Icons.cake,
        title: l.helpContactEditBirthdayTitle,
        body: l.helpContactEditBirthdayBody,
      ),
      HelpEntry(
        icon: Icons.person_pin_outlined,
        title: l.helpContactEditSelfTitle,
        body: l.helpContactEditSelfBody,
      ),
    ],
  ),
  HelpId.cheatsheetWallet => ScreenHelp(
    title: l.helpCheatsheetWalletTitle,
    summary: l.helpCheatsheetWalletSummary,
    entries: [
      HelpEntry(
        icon: Icons.touch_app_outlined,
        title: l.helpCheatsheetWalletTilesTitle,
        body: l.helpCheatsheetWalletTilesBody,
      ),
      HelpEntry(
        icon: Icons.filter_list,
        title: l.helpCheatsheetWalletGroupsTitle,
        body: l.helpCheatsheetWalletGroupsBody,
      ),
      HelpEntry(
        icon: Icons.label_outline,
        title: l.helpCheatsheetWalletTagsTitle,
        body: l.helpCheatsheetWalletTagsBody,
      ),
      HelpEntry(
        icon: Icons.lock_outline,
        title: l.helpCheatsheetWalletLockTitle,
        body: l.helpCheatsheetWalletLockBody,
      ),
    ],
  ),
  HelpId.cheatsheetDetail => ScreenHelp(
    title: l.helpCheatsheetDetailTitle,
    summary: l.helpCheatsheetDetailSummary,
    entries: [
      HelpEntry(
        icon: Icons.list_alt,
        title: l.helpCheatsheetDetailFactsTitle,
        body: l.helpCheatsheetDetailFactsBody,
      ),
      HelpEntry(
        icon: Icons.format_list_numbered,
        title: l.helpCheatsheetDetailKeyPointsTitle,
        body: l.helpCheatsheetDetailKeyPointsBody,
      ),
      HelpEntry(
        icon: Icons.open_in_new,
        title: l.helpCheatsheetDetailOpenSourceTitle,
        body: l.helpCheatsheetDetailOpenSourceBody,
      ),
      HelpEntry(
        icon: Icons.image_outlined,
        title: l.helpCheatsheetDetailHeaderTitle,
        body: l.helpCheatsheetDetailHeaderBody,
      ),
      HelpEntry(
        icon: Icons.lock_outline,
        title: l.helpCheatsheetDetailLockTitle,
        body: l.helpCheatsheetDetailLockBody,
      ),
    ],
  ),
  HelpId.cheatsheetDesigner => ScreenHelp(
    title: l.helpCheatsheetDesignerTitle,
    summary: l.helpCheatsheetDesignerSummary,
    entries: [
      HelpEntry(
        icon: Icons.palette_outlined,
        title: l.helpCheatsheetDesignerLookTitle,
        body: l.helpCheatsheetDesignerLookBody,
      ),
      HelpEntry(
        icon: Icons.emoji_emotions_outlined,
        title: l.helpCheatsheetDesignerIconTitle,
        body: l.helpCheatsheetDesignerIconBody,
      ),
      HelpEntry(
        icon: Icons.add_photo_alternate_outlined,
        title: l.helpCheatsheetDesignerCoverTitle,
        body: l.helpCheatsheetDesignerCoverBody,
      ),
      HelpEntry(
        icon: Icons.format_list_numbered,
        title: l.helpCheatsheetDesignerLayoutTitle,
        body: l.helpCheatsheetDesignerLayoutBody,
      ),
      HelpEntry(
        icon: Icons.link,
        title: l.helpCheatsheetDesignerSourceTitle,
        body: l.helpCheatsheetDesignerSourceBody,
      ),
      HelpEntry(
        icon: Icons.add_reaction_outlined,
        title: l.helpCheatsheetDesignerRowEmojiTitle,
        body: l.helpCheatsheetDesignerRowEmojiBody,
      ),
      HelpEntry(
        icon: Icons.format_color_reset_outlined,
        title: l.helpCheatsheetDesignerResetTitle,
        body: l.helpCheatsheetDesignerResetBody,
      ),
    ],
  ),
  HelpId.noteDetail => ScreenHelp(
    title: l.helpNoteDetailTitle,
    summary: l.helpNoteDetailSummary,
    entries: [
      HelpEntry(
        icon: Icons.push_pin_outlined,
        title: l.helpNoteDetailPinTitle,
        body: l.helpNoteDetailPinBody,
      ),
      HelpEntry(
        icon: Icons.flag_outlined,
        title: l.helpNoteDetailFlagTitle,
        body: l.helpNoteDetailFlagBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpNoteDetailDeleteTitle,
        body: l.helpNoteDetailDeleteBody,
      ),
      HelpEntry(
        icon: Icons.restore,
        title: l.helpNoteDetailRestoreTitle,
        body: l.helpNoteDetailRestoreBody,
      ),
      HelpEntry(
        icon: Icons.open_in_full,
        title: l.helpNoteDetailExpandTitle,
        body: l.helpNoteDetailExpandBody,
      ),
      HelpEntry(
        icon: Icons.open_in_new,
        title: l.helpNoteDetailManageTitle,
        body: l.helpNoteDetailManageBody,
      ),
      HelpEntry(
        icon: Icons.smart_display_outlined,
        title: l.helpNoteDetailVideoLinkTitle,
        body: l.helpNoteDetailVideoLinkBody,
      ),
      HelpEntry(
        icon: Icons.videocam_outlined,
        title: l.helpNoteDetailVideoTitle,
        body: l.helpNoteDetailVideoBody,
      ),
    ],
  ),
  HelpId.notesRecentlyDeleted => ScreenHelp(
    title: l.helpNotesRecentlyDeletedTitle,
    summary: l.helpNotesRecentlyDeletedSummary,
    entries: [
      HelpEntry(
        icon: Icons.restore,
        title: l.helpNotesRecentlyDeletedRestoreTitle,
        body: l.helpNotesRecentlyDeletedRestoreBody,
      ),
      HelpEntry(
        icon: Icons.delete_forever,
        title: l.helpNotesRecentlyDeletedDeleteNowTitle,
        body: l.helpNotesRecentlyDeletedDeleteNowBody,
      ),
      HelpEntry(
        icon: Icons.delete_sweep,
        title: l.helpNotesRecentlyDeletedEmptyTitle,
        body: l.helpNotesRecentlyDeletedEmptyBody,
      ),
    ],
  ),
  HelpId.manageTags => ScreenHelp(
    title: l.helpManageTagsTitle,
    summary: l.helpManageTagsSummary,
    entries: [
      HelpEntry(
        icon: Icons.edit_outlined,
        title: l.helpManageTagsRenameTitle,
        body: l.helpManageTagsRenameBody,
      ),
      HelpEntry(
        icon: Icons.merge,
        title: l.helpManageTagsMergeTitle,
        body: l.helpManageTagsMergeBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpManageTagsDeleteTitle,
        body: l.helpManageTagsDeleteBody,
      ),
    ],
  ),
  HelpId.homeScreenSettings => ScreenHelp(
    title: l.helpHomeScreenSettingsTitle,
    summary: l.helpHomeScreenSettingsSummary,
    entries: [
      HelpEntry(
        icon: Icons.visibility_outlined,
        title: l.helpHomeScreenSettingsSwitchTitle,
        body: l.helpHomeScreenSettingsSwitchBody,
      ),
      HelpEntry(
        icon: Icons.lock_outline,
        title: l.helpHomeScreenSettingsLastTitle,
        body: l.helpHomeScreenSettingsLastBody,
      ),
    ],
  ),
  HelpId.aiProviders => ScreenHelp(
    title: l.helpAiProvidersTitle,
    summary: l.helpAiProvidersSummary,
    entries: [
      HelpEntry(
        icon: Icons.add,
        title: l.helpAiProvidersAddTitle,
        body: l.helpAiProvidersAddBody,
      ),
      HelpEntry(
        icon: Icons.key_outlined,
        title: l.helpAiProvidersKeyTitle,
        body: l.helpAiProvidersKeyBody,
      ),
      HelpEntry(
        icon: Icons.network_check,
        title: l.helpAiProvidersTestTitle,
        body: l.helpAiProvidersTestBody,
      ),
      HelpEntry(
        icon: Icons.star_outline,
        title: l.helpAiProvidersDefaultTitle,
        body: l.helpAiProvidersDefaultBody,
      ),
      HelpEntry(
        icon: Icons.receipt_long_outlined,
        title: l.helpAiProvidersReceiptsTitle,
        body: l.helpAiProvidersReceiptsBody,
      ),
    ],
  ),
  HelpId.videoStorage => ScreenHelp(
    title: l.helpVideoStorageTitle,
    summary: l.helpVideoStorageSummary,
    entries: [
      HelpEntry(
        icon: Icons.download_done_outlined,
        title: l.helpVideoStorageDownloadedTitle,
        body: l.helpVideoStorageDownloadedBody,
      ),
      HelpEntry(
        icon: Icons.offline_pin_outlined,
        title: l.helpVideoStorageKeptOfflineTitle,
        body: l.helpVideoStorageKeptOfflineBody,
      ),
      HelpEntry(
        icon: Icons.cell_tower,
        title: l.helpVideoStorageMobileDataTitle,
        body: l.helpVideoStorageMobileDataBody,
      ),
      HelpEntry(
        icon: Icons.delete_sweep_outlined,
        title: l.helpVideoStorageClearTitle,
        body: l.helpVideoStorageClearBody,
      ),
    ],
  ),
  HelpId.scanProfiles => ScreenHelp(
    title: l.helpScanProfilesTitle,
    summary: l.helpScanProfilesSummary,
    entries: [
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpScanProfilesDeleteTitle,
        body: l.helpScanProfilesDeleteBody,
      ),
    ],
  ),
  HelpId.notesList => ScreenHelp(
    title: l.helpNotesListTitle,
    summary: l.helpNotesListSummary,
    entries: [
      HelpEntry(
        icon: Icons.tune,
        title: l.helpNotesListViewTitle,
        body: l.helpNotesListViewBody,
      ),
      HelpEntry(
        icon: Icons.push_pin,
        title: l.helpNotesListPinnedTitle,
        body: l.helpNotesListPinnedBody,
      ),
      HelpEntry(
        icon: Icons.calendar_today,
        title: l.helpNotesListDatesTitle,
        body: l.helpNotesListDatesBody,
      ),
      HelpEntry(
        icon: Icons.flag,
        title: l.helpNotesListFlagsTitle,
        body: l.helpNotesListFlagsBody,
      ),
      HelpEntry(
        icon: Icons.checklist,
        title: l.helpNotesListSelectTitle,
        body: l.helpNotesListSelectBody,
      ),
      HelpEntry(
        icon: Icons.search,
        title: l.helpNotesListSearchTitle,
        body: l.helpNotesListSearchBody,
      ),
      HelpEntry(
        icon: Icons.manage_search,
        title: l.helpNotesListTokensTitle,
        body: l.helpNotesListTokensBody,
      ),
      HelpEntry(
        icon: Icons.bookmark_add_outlined,
        title: l.helpNotesListSavedTitle,
        body: l.helpNotesListSavedBody,
      ),
      HelpEntry(
        icon: Icons.menu,
        title: l.helpNotesListFilterTitle,
        body: l.helpNotesListFilterBody,
      ),
      HelpEntry(
        icon: Icons.view_sidebar_outlined,
        title: l.helpNotesListSidebarTitle,
        body: l.helpNotesListSidebarBody,
      ),
      HelpEntry(
        icon: Icons.add,
        title: l.helpNotesListChipsTitle,
        body: l.helpNotesListChipsBody,
      ),
      HelpEntry(
        icon: Icons.swipe,
        title: l.helpNotesListSwipesTitle,
        body: l.helpNotesListSwipesBody,
      ),
      HelpEntry(
        icon: Icons.touch_app,
        title: l.helpNotesListLongPressTitle,
        body: l.helpNotesListLongPressBody,
      ),
      HelpEntry(
        icon: Icons.delete_outline,
        title: l.helpNotesListRecentlyDeletedTitle,
        body: l.helpNotesListRecentlyDeletedBody,
      ),
      HelpEntry(
        icon: Icons.label_outline,
        title: l.helpNotesListTagsTitle,
        body: l.helpNotesListTagsBody,
      ),
    ],
  ),
};
