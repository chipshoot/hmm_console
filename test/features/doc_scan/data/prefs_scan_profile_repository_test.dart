import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/prefs_profile_usage_store.dart';
import 'package:hmm_console/features/doc_scan/data/prefs_scan_profile_repository.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

ScanProfile p(String id, {String docType = 'fuelReceipt', String name = 'n'}) =>
    ScanProfile(
      id: id,
      docType: docType,
      name: name,
      matchKeywords: const ['shell'],
      fields: const {},
    );

void main() {
  late SharedPreferences prefs;
  late PrefsProfileUsageStore usage;
  late PrefsScanProfileRepository repo;
  late StreamController<void> changes;
  var bumps = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    usage = PrefsProfileUsageStore(prefs);
    changes = StreamController<void>.broadcast();
    bumps = 0;
    repo = PrefsScanProfileRepository(
      prefs: prefs,
      usage: usage,
      bumpLastModified: () async => bumps++,
      changes: changes.stream,
    );
  });
  tearDown(() => changes.close());

  test('upsert replaces by id and bumps lastModified once', () async {
    await repo.upsert(p('a', name: 'one'));
    expect(bumps, 1);
    await repo.upsert(p('a', name: 'two'));
    expect(bumps, 2);
    final l = await repo.forDocType('fuelReceipt');
    expect(l.length, 1);
    expect(l.single.name, 'two');
  });

  test('forDocType filters by docType', () async {
    await repo.upsert(p('a'));
    await repo.upsert(p('b', docType: 'other'));
    expect((await repo.forDocType('other')).single.id, 'b');
  });

  test(
    'cap 50: the least recently used is evicted, never the new one',
    () async {
      for (var i = 0; i < 50; i++) {
        await repo.upsert(p('p$i'));
      }
      // p0 never used (null oldest); give everyone but p7 a use.
      for (var i = 0; i < 50; i++) {
        if (i != 7) await usage.recordScan('p$i', passed: true);
      }
      await repo.upsert(p('new'));
      final ids = (await repo.forDocType(
        'fuelReceipt',
      )).map((e) => e.id).toSet();
      expect(ids.length, 50);
      expect(ids.contains('new'), isTrue);
      expect(ids.contains('p7'), isFalse);
    },
  );

  test(
    'cap 50: new profile survives even when everything else is newer',
    () async {
      for (var i = 0; i < 50; i++) {
        await repo.upsert(p('p$i'));
        await usage.recordScan('p$i', passed: true);
      }
      await repo.upsert(p('new'));
      final ids = (await repo.forDocType(
        'fuelReceipt',
      )).map((e) => e.id).toSet();
      expect(ids.contains('new'), isTrue);
      expect(ids.length, 50);
    },
  );

  test('delete forgets usage and bumps', () async {
    await repo.upsert(p('a'));
    await usage.recordScan('a', passed: true);
    final before = bumps;
    await repo.delete('a');
    expect(bumps, before + 1);
    expect(await repo.forDocType('fuelReceipt'), isEmpty);
    expect(await usage.all(), isEmpty);
  });

  test('watch emits current list then again on each change', () async {
    await repo.upsert(p('a'));
    final seen = <int>[];
    final sub = repo.watch('fuelReceipt').listen((l) => seen.add(l.length));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(seen, [1]);
    await prefs.setString(
      'docScan.profiles',
      jsonEncode([p('a').toJson(), p('b').toJson()]),
    );
    changes.add(null);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(seen, [1, 2]);
    await sub.cancel();
  });

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('a local upsert alone makes watch re-emit', () async {
    final seen = <List<String>>[];
    final sub = repo
        .watch('fuelReceipt')
        .listen((l) => seen.add([for (final p in l) p.id]));
    await settle();
    await repo.upsert(p('a'));
    await settle();
    expect(seen.last, ['a']);
    await sub.cancel();
  });

  test('a local delete alone makes watch re-emit', () async {
    await repo.upsert(p('a'));
    final seen = <int>[];
    final sub = repo.watch('fuelReceipt').listen((l) => seen.add(l.length));
    await settle();
    await repo.delete('a');
    await settle();
    expect(seen.last, 0);
    await sub.cancel();
  });

  test('malformed entries and bad JSON never crash loading', () async {
    await prefs.setString(
      'docScan.profiles',
      jsonEncode([
        {'id': 5},
        'junk',
        {'id': ''},
        p('good').toJson(),
      ]),
    );
    final l = await repo.forDocType('fuelReceipt');
    expect(l.map((e) => e.id), ['good']);
    await prefs.setString('docScan.profiles', '{not json');
    expect(await repo.forDocType('fuelReceipt'), isEmpty);
    await prefs.setString('docScan.profiles', '{"a":1}');
    expect(await repo.forDocType('fuelReceipt'), isEmpty);
  });
}
