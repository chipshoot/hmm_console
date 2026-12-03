import '../data/data_mode.dart';
import '../../features/doc_scan/domain/receipts/service/receipt_draft.dart';

/// How much each Notes list row shows. Per device.
enum NoteRowDensity { compact, standard, rich }

/// One immutable, typed document holding every device-local setting. Persisted
/// as a single JSON blob (see SettingsController). Roaming settings and secrets
/// are NOT here.
class AppSettings {
  const AppSettings({
    this.dataMode = DataMode.local,
    this.cloudProvider = CloudProvider.onedrive,
    this.geoCaptureEnabled = false,
    this.receiptExtractorMode = ReceiptExtractorMode.onDevice,
    this.receiptCloudConsent = false,
    this.launcherRecents = const [],
    this.notesFilterUsage = const {},
    this.notesRowDensity = NoteRowDensity.standard,
    this.notesLastFlagColor = 0,
    this.notesRecentSearches = const [],
    this.notesSidebarHidden = false,
    this.contactsSidebarHidden = false,
    this.healthHubLogs,
    this.dashboardIntroCardSeen = false,
    this.onboardingCompleted = false,
    this.quickPanelEnabled = true,
    this.quickPanelHintShown = false,
    this.videoUploadOnMobileData = false,
    this.glucoseReportLanguage,
    this.localDbPath,
    this.cloudStorageVaultPath,
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;
  static const AppSettings defaults = AppSettings();

  final DataMode dataMode;
  final CloudProvider cloudProvider;
  final bool geoCaptureEnabled;
  final ReceiptExtractorMode receiptExtractorMode;
  final bool receiptCloudConsent;
  final List<String> launcherRecents;
  final Map<String, int> notesFilterUsage;
  final NoteRowDensity notesRowDensity;

  /// The flag colour last applied from the Notes list; 0 until one is used.
  /// An unknown value is kept (a newer build may have more colours).
  final int notesLastFlagColor;

  /// Per-device recent notes searches, stored as raw JSON maps (core/ must not
  /// import features/; the notes-side notifier converts them).
  final List<Map<String, Object?>> notesRecentSearches;

  /// Whether the Notes side panel is hidden where it would dock (wide
  /// screens). Per device; false shows it, as before the toggle existed.
  final bool notesSidebarHidden;

  /// Contacts: the docked sidebar is hidden (wide screens; per device).
  final bool contactsSidebarHidden;

  /// Health hub: the log ids shown, in order (per device). Null shows every
  /// built log in registry order.
  final List<String>? healthHubLogs;
  final bool dashboardIntroCardSeen;
  final bool onboardingCompleted;
  final bool quickPanelEnabled;
  final bool quickPanelHintShown;

  /// Per device: let video uploads and Keep offline downloads use mobile
  /// data. Off means they wait for Wi-Fi.
  final bool videoUploadOnMobileData;

  /// Glucose report: the language code the document is drawn in (per
  /// device). Null follows the app's language.
  final String? glucoseReportLanguage;
  final String? localDbPath;
  final String? cloudStorageVaultPath;
  final int schemaVersion;

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    DataMode dataMode() => switch (j['dataMode']) {
      'cloudStorage' => DataMode.cloudStorage,
      'cloudApi' || 'api' => DataMode.cloudApi,
      _ => DataMode.local,
    };
    final recents =
        (j['launcherRecents'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final usage =
        (j['notesFilterUsage'] as Map?)?.map(
          (k, v) => MapEntry(k as String, (v as num).toInt()),
        ) ??
        const <String, int>{};
    final recentSearches = [
      if (j['notesRecentSearches'] case final List l)
        for (final e in l)
          if (e is Map) Map<String, Object?>.from(e),
    ];
    return AppSettings(
      dataMode: dataMode(),
      cloudProvider: CloudProvider.values.firstWhere(
        (c) => c.name == j['cloudProvider'],
        orElse: () => CloudProvider.onedrive,
      ),
      geoCaptureEnabled: j['geoCaptureEnabled'] as bool? ?? false,
      receiptExtractorMode: ReceiptExtractorMode.fromWire(
        j['receiptExtractorMode'] as String?,
      ),
      receiptCloudConsent: j['receiptCloudConsent'] as bool? ?? false,
      launcherRecents: recents,
      notesFilterUsage: usage,
      notesRowDensity: NoteRowDensity.values.firstWhere(
        (d) => d.name == j['notesRowDensity'],
        orElse: () => NoteRowDensity.standard,
      ),
      notesLastFlagColor: (j['notesLastFlagColor'] as num?)?.toInt() ?? 0,
      notesRecentSearches: recentSearches,
      notesSidebarHidden: j['notesSidebarHidden'] as bool? ?? false,
      contactsSidebarHidden: j['contactsSidebarHidden'] as bool? ?? false,
      healthHubLogs: (j['healthHubLogs'] as List?)
          ?.whereType<String>()
          .toList(),
      dashboardIntroCardSeen: j['dashboardIntroCardSeen'] as bool? ?? false,
      onboardingCompleted: j['onboardingCompleted'] as bool? ?? false,
      quickPanelEnabled: j['quickPanelEnabled'] as bool? ?? true,
      quickPanelHintShown: j['quickPanelHintShown'] as bool? ?? false,
      videoUploadOnMobileData: j['videoUploadOnMobileData'] as bool? ?? false,
      glucoseReportLanguage: j['glucoseReportLanguage'] as String?,
      localDbPath: j['localDbPath'] as String?,
      cloudStorageVaultPath: j['cloudStorageVaultPath'] as String?,
      schemaVersion:
          (j['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
    );
  }

  Map<String, dynamic> toJson() => {
    'dataMode': dataMode.name,
    'cloudProvider': cloudProvider.name,
    'geoCaptureEnabled': geoCaptureEnabled,
    'receiptExtractorMode': receiptExtractorMode.wire,
    'receiptCloudConsent': receiptCloudConsent,
    'launcherRecents': launcherRecents,
    'notesFilterUsage': notesFilterUsage,
    'notesRowDensity': notesRowDensity.name,
    'notesLastFlagColor': notesLastFlagColor,
    'notesRecentSearches': notesRecentSearches,
    'notesSidebarHidden': notesSidebarHidden,
    'contactsSidebarHidden': contactsSidebarHidden,
    if (healthHubLogs != null) 'healthHubLogs': healthHubLogs,
    'dashboardIntroCardSeen': dashboardIntroCardSeen,
    'onboardingCompleted': onboardingCompleted,
    'quickPanelEnabled': quickPanelEnabled,
    'quickPanelHintShown': quickPanelHintShown,
    'videoUploadOnMobileData': videoUploadOnMobileData,
    if (glucoseReportLanguage != null)
      'glucoseReportLanguage': glucoseReportLanguage,
    if (localDbPath != null) 'localDbPath': localDbPath,
    if (cloudStorageVaultPath != null)
      'cloudStorageVaultPath': cloudStorageVaultPath,
    'schemaVersion': schemaVersion,
  };

  AppSettings copyWith({
    DataMode? dataMode,
    CloudProvider? cloudProvider,
    bool? geoCaptureEnabled,
    ReceiptExtractorMode? receiptExtractorMode,
    bool? receiptCloudConsent,
    List<String>? launcherRecents,
    Map<String, int>? notesFilterUsage,
    NoteRowDensity? notesRowDensity,
    int? notesLastFlagColor,
    List<Map<String, Object?>>? notesRecentSearches,
    bool? notesSidebarHidden,
    bool? contactsSidebarHidden,
    List<String>? healthHubLogs,
    bool? dashboardIntroCardSeen,
    bool? onboardingCompleted,
    bool? quickPanelEnabled,
    bool? quickPanelHintShown,
    bool? videoUploadOnMobileData,
    String? glucoseReportLanguage,
    String? localDbPath,
    String? cloudStorageVaultPath,
  }) => AppSettings(
    dataMode: dataMode ?? this.dataMode,
    cloudProvider: cloudProvider ?? this.cloudProvider,
    geoCaptureEnabled: geoCaptureEnabled ?? this.geoCaptureEnabled,
    receiptExtractorMode: receiptExtractorMode ?? this.receiptExtractorMode,
    receiptCloudConsent: receiptCloudConsent ?? this.receiptCloudConsent,
    launcherRecents: launcherRecents ?? this.launcherRecents,
    notesFilterUsage: notesFilterUsage ?? this.notesFilterUsage,
    notesRowDensity: notesRowDensity ?? this.notesRowDensity,
    notesLastFlagColor: notesLastFlagColor ?? this.notesLastFlagColor,
    notesRecentSearches: notesRecentSearches ?? this.notesRecentSearches,
    notesSidebarHidden: notesSidebarHidden ?? this.notesSidebarHidden,
    contactsSidebarHidden: contactsSidebarHidden ?? this.contactsSidebarHidden,
    healthHubLogs: healthHubLogs ?? this.healthHubLogs,
    dashboardIntroCardSeen:
        dashboardIntroCardSeen ?? this.dashboardIntroCardSeen,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    quickPanelEnabled: quickPanelEnabled ?? this.quickPanelEnabled,
    quickPanelHintShown: quickPanelHintShown ?? this.quickPanelHintShown,
    videoUploadOnMobileData:
        videoUploadOnMobileData ?? this.videoUploadOnMobileData,
    glucoseReportLanguage: glucoseReportLanguage ?? this.glucoseReportLanguage,
    localDbPath: localDbPath ?? this.localDbPath,
    cloudStorageVaultPath: cloudStorageVaultPath ?? this.cloudStorageVaultPath,
    schemaVersion: schemaVersion,
  );
}
