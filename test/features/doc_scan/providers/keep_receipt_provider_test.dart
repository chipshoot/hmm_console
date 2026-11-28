import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/providers/keep_receipt_provider.dart';
import 'package:hmm_console/features/settings/data/syncable_settings_repository.dart';
import 'package:hmm_console/features/settings/providers/settings_bus_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo extends SyncableSettingsRepository {
  int bumps = 0;
  @override
  Future<DateTime> bumpLastModified() async {
    bumps++;
    return DateTime.now();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer make(_FakeRepo repo) {
    final c = ProviderContainer(
      overrides: [syncableSettingsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('keepReceipt defaults true, set(false) persists and bumps', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = _FakeRepo();
    final c = make(repo);
    expect(c.read(keepReceiptProvider), isTrue);
    await Future<void>.delayed(Duration.zero);
    await c.read(keepReceiptProvider.notifier).set(false);
    expect(c.read(keepReceiptProvider), isFalse);
    expect(repo.bumps, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('docScan.keepReceipt'), false);
  });

  test('re-reads prefs when the settings bus ticks', () async {
    SharedPreferences.setMockInitialValues({'docScan.keepReceipt': true});
    final c = make(_FakeRepo());
    c.listen(keepReceiptProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(c.read(keepReceiptProvider), isTrue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('docScan.keepReceipt', false);
    c.read(settingsBusProvider.notifier).bump();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(keepReceiptProvider), isFalse);
  });
}
