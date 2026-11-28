import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/settings/data/syncable_settings_repository.dart';
import 'package:hmm_console/features/settings/domain/syncable_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'SyncableSettings round-trips docScanProfiles and docScanKeepReceipt',
    () {
      final b = SyncableSettings.defaults().copyWith(
        docScanProfiles: '[{"id":"a"}]',
        docScanKeepReceipt: false,
      );
      final back = SyncableSettings.fromJson(b.toJson());
      expect(back.docScanProfiles, '[{"id":"a"}]');
      expect(back.docScanKeepReceipt, false);
    },
  );

  test('absent values stay absent', () {
    final json = SyncableSettings.defaults().toJson();
    expect(json.containsKey('docScanProfiles'), isFalse);
    expect(json.containsKey('docScanKeepReceipt'), isFalse);
    final back = SyncableSettings.fromJson(json);
    expect(back.docScanProfiles, isNull);
    expect(back.docScanKeepReceipt, isNull);
  });

  test('a wrong-typed value in JSON is ignored, not thrown', () {
    final json = SyncableSettings.defaults().toJson()
      ..['docScanProfiles'] = 5
      ..['docScanKeepReceipt'] = 'yes';
    final back = SyncableSettings.fromJson(json);
    expect(back.docScanProfiles, isNull);
    expect(back.docScanKeepReceipt, isNull);
  });

  test(
    'repository reads/writes both keys between prefs and the bundle',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SyncableSettingsRepository();
      await repo.apply(
        SyncableSettings.defaults().copyWith(
          docScanProfiles: '[]',
          docScanKeepReceipt: false,
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(SyncableSettingsRepository.docScanProfilesKey),
        '[]',
      );
      expect(
        prefs.getBool(SyncableSettingsRepository.docScanKeepReceiptKey),
        false,
      );
      expect(SyncableSettingsRepository.docScanProfilesKey, 'docScan.profiles');
      expect(
        SyncableSettingsRepository.docScanKeepReceiptKey,
        'docScan.keepReceipt',
      );
      final read = await repo.read();
      expect(read.docScanProfiles, '[]');
      expect(read.docScanKeepReceipt, false);
    },
  );

  test(
    'apply with null leaves local values alone; read null when unset',
    () async {
      SharedPreferences.setMockInitialValues({'docScan.keepReceipt': false});
      final repo = SyncableSettingsRepository();
      await repo.apply(SyncableSettings.defaults());
      expect((await repo.read()).docScanKeepReceipt, false);
      SharedPreferences.setMockInitialValues({});
      expect((await repo.read()).docScanProfiles, isNull);
    },
  );
}
