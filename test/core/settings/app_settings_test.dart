import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/settings/app_settings.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';

void main() {
  test('defaults match the legacy per-setting defaults', () {
    const s = AppSettings.defaults;
    expect(s.dataMode, DataMode.local);
    expect(s.cloudProvider, CloudProvider.onedrive);
    expect(s.geoCaptureEnabled, false);
    expect(s.receiptExtractorMode, ReceiptExtractorMode.onDevice);
    expect(s.receiptCloudConsent, false);
    expect(s.launcherRecents, const <String>[]);
    expect(s.notesFilterUsage, const <String, int>{});
    expect(s.dashboardIntroCardSeen, false);
    expect(s.onboardingCompleted, false);
    expect(s.localDbPath, isNull);
    expect(s.cloudStorageVaultPath, isNull);
    expect(s.schemaVersion, 1);
  });

  test('round-trips through JSON', () {
    const s = AppSettings(
      dataMode: DataMode.cloudApi,
      cloudProvider: CloudProvider.onedrive,
      geoCaptureEnabled: true,
      receiptExtractorMode: ReceiptExtractorMode.cloudAi,
      receiptCloudConsent: true,
      launcherRecents: ['a', 'b'],
      notesFilterUsage: {'notes': 3},
      dashboardIntroCardSeen: true,
      onboardingCompleted: true,
      localDbPath: '/tmp/x.db',
      cloudStorageVaultPath: '/Vault',
    );
    final back = AppSettings.fromJson(s.toJson());
    expect(back.dataMode, DataMode.cloudApi);
    expect(back.receiptExtractorMode, ReceiptExtractorMode.cloudAi);
    expect(back.launcherRecents, ['a', 'b']);
    expect(back.notesFilterUsage, {'notes': 3});
    expect(back.localDbPath, '/tmp/x.db');
    expect(back.cloudStorageVaultPath, '/Vault');
  });

  test('fromJson fills missing keys with defaults and ignores unknowns', () {
    final s = AppSettings.fromJson({'dataMode': 'cloudStorage', 'zzz': 1});
    expect(s.dataMode, DataMode.cloudStorage);
    expect(s.onboardingCompleted, false);
  });

  test('copyWith changes only the named field', () {
    final s = AppSettings.defaults.copyWith(onboardingCompleted: true);
    expect(s.onboardingCompleted, true);
    expect(s.dataMode, DataMode.local);
  });

  test('density round-trips and defaults to standard', () {
    expect(AppSettings.fromJson({}).notesRowDensity, NoteRowDensity.standard);
    expect(
      AppSettings.fromJson({'notesRowDensity': 'bogus'}).notesRowDensity,
      NoteRowDensity.standard,
    );
    final s = const AppSettings().copyWith(
      notesRowDensity: NoteRowDensity.rich,
    );
    expect(s.toJson()['notesRowDensity'], 'rich');
    expect(
      AppSettings.fromJson(s.toJson()).notesRowDensity,
      NoteRowDensity.rich,
    );
  });

  test(
    'notesLastFlagColor defaults to 0, round-trips, keeps unknown values',
    () {
      expect(AppSettings.defaults.notesLastFlagColor, 0);
      expect(AppSettings.fromJson({}).notesLastFlagColor, 0);
      final s = const AppSettings().copyWith(notesLastFlagColor: 4);
      expect(s.toJson()['notesLastFlagColor'], 4);
      expect(AppSettings.fromJson(s.toJson()).notesLastFlagColor, 4);
      expect(
        AppSettings.fromJson({'notesLastFlagColor': 9}).notesLastFlagColor,
        9,
      );
    },
  );

  test('notesSidebarHidden defaults to false and round-trips', () {
    expect(AppSettings.defaults.notesSidebarHidden, isFalse);
    expect(AppSettings.fromJson({}).notesSidebarHidden, isFalse);
    final s = const AppSettings().copyWith(notesSidebarHidden: true);
    expect(s.toJson()['notesSidebarHidden'], isTrue);
    expect(AppSettings.fromJson(s.toJson()).notesSidebarHidden, isTrue);
  });

  test('glucoseReportLanguage defaults to null and round-trips', () {
    expect(AppSettings.defaults.glucoseReportLanguage, isNull);
    expect(AppSettings.fromJson({}).glucoseReportLanguage, isNull);
    expect(
      AppSettings.defaults.toJson(),
      isNot(contains('glucoseReportLanguage')),
    );
    final s = const AppSettings().copyWith(glucoseReportLanguage: 'en');
    expect(s.toJson()['glucoseReportLanguage'], 'en');
    expect(AppSettings.fromJson(s.toJson()).glucoseReportLanguage, 'en');
  });
}
