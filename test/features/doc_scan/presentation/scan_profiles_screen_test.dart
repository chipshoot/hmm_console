import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/help/help_button.dart';
import 'package:hmm_console/core/help/help_registry.dart';
import 'package:hmm_console/core/navigation/route_names.dart';
import 'package:hmm_console/core/theme/theme.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile_repository.dart';
import 'package:hmm_console/features/doc_scan/presentation/receipt_extraction_settings_section.dart';
import 'package:hmm_console/features/doc_scan/presentation/scan_profiles_screen.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements ScanProfileRepository {
  _FakeRepo(List<ScanProfile> initial) : _items = [...initial];
  final List<ScanProfile> _items;
  final _ctl = StreamController<List<ScanProfile>>.broadcast();

  @override
  Future<List<ScanProfile>> forDocType(String docType) async => [..._items];

  @override
  Stream<List<ScanProfile>> watch(String docType) async* {
    yield [..._items];
    yield* _ctl.stream;
  }

  @override
  Future<void> upsert(ScanProfile p) async {
    _items.removeWhere((e) => e.id == p.id);
    _items.add(p);
    _ctl.add([..._items]);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
    _ctl.add([..._items]);
  }
}

class _FakeUsage implements ProfileUsageStore {
  _FakeUsage(this.data);
  final Map<String, ProfileUsage> data;
  @override
  Future<Map<String, ProfileUsage>> all() async => data;
  @override
  Future<void> recordScan(String id, {required bool passed}) async {}
  @override
  Future<void> recordReplayMatch(String id) async {}
  @override
  Future<void> forget(String id) async {}
}

ScanProfile _p(String id, String name, ProfileStatus s) => ScanProfile(
  id: id,
  docType: 'fuelReceipt',
  name: name,
  matchKeywords: [name],
  fields: const {},
  status: s,
);

Widget _host(_FakeRepo repo, _FakeUsage usage, Widget home) => ProviderScope(
  overrides: [
    scanProfileRepositoryProvider.overrideWith((ref) async => repo),
    profileUsageStoreProvider.overrideWith((ref) async => usage),
  ],
  child: MaterialApp(
    theme: AppTheme.lightThemeData,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void main() {
  final shell = _p('a', 'Costco', ProfileStatus.trusted);
  final esso = _p('b', 'Esso', ProfileStatus.draft);
  final usage = _FakeUsage({
    'a': ProfileUsage(successCount: 5, lastUsed: DateTime(2026, 11, 20)),
  });

  testWidgets('lists profiles with status, scan count, last used', (t) async {
    final repo = _FakeRepo([shell, esso]);
    await t.pumpWidget(_host(repo, usage, const ScanProfilesScreen()));
    await t.pumpAndSettle();
    expect(find.text('Costco'), findsOneWidget);
    expect(find.text('Esso'), findsOneWidget);
    expect(find.textContaining('Trusted'), findsOneWidget);
    expect(find.textContaining('Learning'), findsOneWidget);
    expect(find.textContaining('5 scans'), findsOneWidget);
    expect(find.textContaining('0 scans'), findsOneWidget);
    expect(find.textContaining('Never used'), findsOneWidget);
    expect(find.textContaining('Nov 20'), findsOneWidget);
  });

  testWidgets('empty state', (t) async {
    await t.pumpWidget(_host(_FakeRepo([]), usage, const ScanProfilesScreen()));
    await t.pumpAndSettle();
    expect(
      find.text('No store profiles yet. Scan a fuel receipt to start one.'),
      findsOneWidget,
    );
  });

  testWidgets('delete removes, undo restores the same profile', (t) async {
    final repo = _FakeRepo([shell, esso]);
    await t.pumpWidget(_host(repo, usage, const ScanProfilesScreen()));
    await t.pumpAndSettle();

    await t.drag(find.text('Costco'), const Offset(-600, 0));
    await t.pumpAndSettle();
    expect(find.text('Costco'), findsNothing);
    expect(find.text('Esso'), findsOneWidget);
    expect((await repo.forDocType('fuelReceipt')).map((e) => e.id), ['b']);

    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(find.text('Costco'), findsOneWidget);
    final restored = (await repo.forDocType(
      'fuelReceipt',
    )).singleWhere((e) => e.id == 'a');
    expect(identical(restored, shell), isTrue);
  });

  testWidgets('has a HelpButton and the help entry resolves', (t) async {
    await t.pumpWidget(_host(_FakeRepo([]), usage, const ScanProfilesScreen()));
    await t.pumpAndSettle();
    expect(find.byType(HelpButton), findsOneWidget);
    final h = helpFor(
      HelpId.scanProfiles,
      lookupAppLocalizations(const Locale('en')),
    );
    expect(h.entries.map((e) => e.icon), contains(Icons.delete_outline));
  });

  testWidgets('settings section row navigates to /settings/scan-profiles', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const Scaffold(body: ReceiptExtractionSettingsSection()),
          routes: [
            GoRoute(
              path: 'settings/scan-profiles',
              name: RouterNames.scanProfiles.name,
              builder: (_, _) => const ScanProfilesScreen(),
            ),
          ],
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          scanProfileRepositoryProvider.overrideWith(
            (ref) async => _FakeRepo([shell]),
          ),
          profileUsageStoreProvider.overrideWith((ref) async => usage),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightThemeData,
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pump();
    await t.tap(find.text('Scan profiles'));
    await t.pumpAndSettle();
    expect(find.byType(ScanProfilesScreen), findsOneWidget);
  });
}
