import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/prefs_profile_usage_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late PrefsProfileUsageStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'docScan.profiles': '[]'});
    prefs = await SharedPreferences.getInstance();
    store = PrefsProfileUsageStore(prefs);
  });

  test('recordScan never rewrites docScan.profiles', () async {
    final before = prefs.getString('docScan.profiles');
    await store.recordScan('a', passed: true);
    await store.recordScan('a', passed: false);
    expect(prefs.getString('docScan.profiles'), before);
    expect(prefs.getKeys().where((k) => k.startsWith('docScan.usage.')), [
      'docScan.usage.a',
    ]);
  });

  test(
    'failStreak increments and resets on success; replay matches count',
    () async {
      await store.recordScan('a', passed: false);
      await store.recordScan('a', passed: false);
      var u = (await store.all())['a']!;
      expect(u.failStreak, 2);
      expect(u.successCount, 0);
      expect(u.lastUsed, isNotNull);
      await store.recordScan('a', passed: true);
      u = (await store.all())['a']!;
      expect(u.failStreak, 0);
      expect(u.successCount, 1);
      await store.recordReplayMatch('a');
      await store.recordReplayMatch('a');
      expect((await store.all())['a']!.replayMatches, 2);
    },
  );

  test('forget removes the counters; all ignores corrupt entries', () async {
    await store.recordScan('a', passed: true);
    await prefs.setString('docScan.usage.bad', '{nope');
    expect((await store.all()).keys, ['a']);
    await store.forget('a');
    expect(await store.all(), isEmpty);
  });
}
