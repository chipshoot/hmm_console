import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/picker/image_attachment_picker.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/core/data/attachments/scanner/document_scanner.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/data/vault/vault_session.dart';
import 'package:hmm_console/core/data/vault/vault_store.dart';
import 'package:hmm_console/core/navigation/health_routes.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/health_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/features/driver_licence/presentation/widgets/vault_locked_notice.dart';
import 'package:hmm_console/features/health/data/i_health_card_repository.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';
import 'package:hmm_console/features/health/presentation/screens/health_card_show_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);
PickedImageBytes _page(String n) =>
    PickedImageBytes(bytes: _png, originalName: n, contentType: 'image/png');

const _photo = VaultRef(
  path: 'notes/1/sensitive/old-front.png',
  contentType: 'image/png',
  byteSize: 3,
  sensitive: true,
);

class _Repo implements IHealthCardRepository {
  _Repo(this.card, {this.failSave = false, this.failLoad = false});
  HealthCard? card;
  final bool failSave;
  final bool failLoad;
  @override
  Future<HealthCard?> getCard() async {
    if (failLoad) throw StateError('database unavailable');
    return card;
  }

  @override
  Future<HealthCard> saveCard(HealthCard c) async {
    if (failSave) throw StateError('disk full');
    return card = c;
  }

  @override
  Future<int?> noteId() async => 1;
  @override
  Future<String?> noteUuid() async => 'u-card';
}

class _Vault extends VaultSessionController {
  _Vault(this.status);
  final VaultStatus status;
  @override
  VaultStatus build() => status;
  @override
  Future<void> refresh() async => state = status;
}

/// One scan per side: returns the next page each time (front, then back).
class _Scanner implements DocumentScanner {
  _Scanner(this.pages);
  final List<PickedImageBytes> pages;
  int scans = 0;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<PickedImageBytes>> scan() async =>
      pages.isEmpty ? const [] : [pages[scans++ % pages.length]];
}

class _Pipeline implements ScanPipeline {
  _Pipeline(this.draft, {this.fail = false});
  final HealthCardDraft draft;
  final bool fail;
  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async {
    if (fail) throw StateError('text recognizer crashed');
    return ScanChecked(draft: draft, via: ReaderKind.onDevice)
        as ScanOutcome<D>;
  }
}

class _Picker implements IImageAttachmentPicker {
  @override
  Future<VaultRef> persistToVault({
    required int noteId,
    required Uint8List bytes,
    required String originalName,
    String? contentTypeHint,
    bool sensitive = false,
  }) async => VaultRef(
    path: 'notes/$noteId/sensitive/$originalName',
    contentType: 'image/png',
    byteSize: bytes.length,
    sensitive: sensitive,
  );
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Store implements IVaultStore {
  final deleted = <String>[];
  @override
  Future<void> delete(String path) async => deleted.add(path);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Future<GoRouter> _mount(
  WidgetTester t, {
  required _Repo repo,
  VaultStatus vault = VaultStatus.unlocked,
  HealthCardDraft draft = const HealthCardDraft(),
  String location = '/health/card',
  _Store? store,
  int pages = 2,
  bool failScan = false,
}) async {
  t.view.physicalSize = const Size(400, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      ...healthRoutes,
    ],
  );
  final overrides = <Override>[
    healthCardRepositoryModeProvider.overrideWithValue(repo),
    vaultSessionProvider.overrideWith(() => _Vault(vault)),
    documentScannerProvider.overrideWithValue(
      _Scanner([_page('front.png'), _page('back.png')].take(pages).toList()),
    ),
    scanPipelineProvider.overrideWithValue(_Pipeline(draft, fail: failScan)),
    imageAttachmentPickerProvider.overrideWith((ref) async => _Picker()),
    vaultStoreProvider.overrideWith((ref) async => store ?? _Store()),
  ];
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  router.push(location);
  await t.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('the number is masked and Copy copies all of it', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _mount(
      t,
      repo: _Repo(const HealthCard(number: '1234567890', versionCode: 'AB')),
    );
    expect(find.text('•••••••890  AB'), findsOneWidget);
    await t.tap(find.byKey(const Key('health-card-copy-number')));
    await t.pumpAndSettle();
    expect(copied, '1234567890');
    expect(find.text('Number copied'), findsOneWidget);
  });

  testWidgets('a locked vault shows the locked notice, not a photo', (t) async {
    await _mount(
      t,
      repo: _Repo(const HealthCard(number: '1', frontImage: _photo)),
      vault: VaultStatus.locked,
    );
    expect(find.byType(VaultLockedNotice), findsOneWidget);
  });

  testWidgets('renewing without a read expiry: kept, marked, warned, saved', (
    t,
  ) async {
    final repo = _Repo(
      HealthCard(
        province: 'Ontario',
        number: '1234567890',
        versionCode: 'AB',
        expiryDate: DateTime(2024, 5, 12),
        frontImage: _photo,
      ),
    );
    final store = _Store();
    await _mount(
      t,
      repo: repo,
      draft: const HealthCardDraft(number: '1234567890', versionCode: 'CD'),
      location: '/health/card/edit?renew=1',
      store: store,
    );
    await t.tap(find.byKey(const Key('health-card-photo-front')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const Key('health-card-not-read-expiryDate')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('health-card-expiry-unchanged-warning')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('health-card-save')));
    await t.pumpAndSettle();
    expect(repo.card!.versionCode, 'CD');
    expect(repo.card!.expiryDate, DateTime(2024, 5, 12));
    expect(repo.card!.frontImage!.path, 'notes/1/sensitive/front.png');
    expect(store.deleted, [_photo.path]);
  });

  testWidgets('scanning a new card fills the empty fields', (t) async {
    final repo = _Repo(null);
    await _mount(
      t,
      repo: repo,
      draft: HealthCardDraft(
        number: '1234567890',
        versionCode: 'AB',
        expiryDate: DateTime(2029, 5, 12),
      ),
      location: '/health/card/edit',
    );
    expect(find.byKey(const Key('health-card-scan')), findsNothing);
    await t.tap(find.byKey(const Key('health-card-photo-front')));
    await t.pumpAndSettle();
    expect(find.text('Filled 3 fields from the card'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
  });

  const back = VaultRef(
    path: 'notes/1/sensitive/old-back.png',
    contentType: 'image/png',
    byteSize: 3,
    sensitive: true,
  );

  testWidgets('locked vault on the card screen offers a working Unlock', (
    t,
  ) async {
    await _mount(
      t,
      repo: _Repo(const HealthCard(number: '1', frontImage: _photo)),
      vault: VaultStatus.locked,
    );
    expect(find.byKey(const Key('licenceUnlockButton')), findsOneWidget);
  });

  testWidgets('tapping Back scans only the back', (t) async {
    final repo = _Repo(
      const HealthCard(number: '1234567890', frontImage: _photo),
    );
    await _mount(
      t,
      repo: repo,
      draft: HealthCardDraft(issuedDate: DateTime(2024, 5, 12)),
      location: '/health/card/edit',
    );
    await t.tap(find.byKey(const Key('health-card-photo-back')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-card-save')));
    await t.pumpAndSettle();
    expect(repo.card!.frontImage, _photo);
    expect(repo.card!.backImage!.path, 'notes/1/sensitive/front.png');
    expect(repo.card!.issuedDate, DateTime(2024, 5, 12));
  });

  testWidgets('a failed save says so', (t) async {
    await _mount(
      t,
      repo: _Repo(const HealthCard(number: '1'), failSave: true),
      location: '/health/card/edit',
    );
    await t.tap(find.byKey(const Key('health-card-save')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't save the health card"), findsOneWidget);
  });

  testWidgets('a load error is not shown as "no card"', (t) async {
    await _mount(t, repo: _Repo(null, failLoad: true));
    expect(find.text("Couldn't load the health card"), findsOneWidget);
    expect(find.byKey(const Key('health-card-add')), findsNothing);
  });

  testWidgets('a photo can be removed', (t) async {
    final repo = _Repo(const HealthCard(number: '1', frontImage: _photo));
    final store = _Store();
    await _mount(t, repo: repo, location: '/health/card/edit', store: store);
    await t.tap(find.byKey(const Key('health-card-remove-front')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-card-save')));
    await t.pumpAndSettle();
    expect(repo.card!.frontImage, isNull);
    expect(store.deleted, [_photo.path]);
  });

  testWidgets('renewing with only the front scanned drops the old back', (
    t,
  ) async {
    final repo = _Repo(
      HealthCard(
        number: '1234567890',
        expiryDate: DateTime(2024, 5, 12),
        frontImage: _photo,
        backImage: back,
      ),
    );
    final store = _Store();
    await _mount(
      t,
      repo: repo,
      draft: HealthCardDraft(expiryDate: DateTime(2029, 5, 12)),
      location: '/health/card/edit?renew=1',
      store: store,
      pages: 1,
    );
    await t.tap(find.byKey(const Key('health-card-photo-front')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-card-save')));
    await t.pumpAndSettle();
    expect(repo.card!.backImage, isNull);
    expect(store.deleted, containsAll([_photo.path, back.path]));
  });

  testWidgets('a scan that fails says so', (t) async {
    await _mount(
      t,
      repo: _Repo(const HealthCard(number: '1')),
      location: '/health/card/edit',
      failScan: true,
    );
    await t.tap(find.byKey(const Key('health-card-photo-front')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't read the card"), findsOneWidget);
  });

  group('full-screen photo', () {
    const card = HealthCard(
      number: '1234567890',
      versionCode: 'AB',
      frontImage: _photo,
      backImage: back,
    );

    testWidgets('tapping Back opens the back full screen; a tap flips it', (
      t,
    ) async {
      await _mount(t, repo: _Repo(card));
      await t.tap(find.byKey(const Key('health-card-view-back')));
      await t.pumpAndSettle();
      expect(find.byType(HealthCardShowScreen), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byKey(const Key('health-card-show-side')), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      await t.tap(find.byKey(const Key('health-card-show-image')));
      await t.pumpAndSettle();
      expect(find.text('Front'), findsOneWidget);
    });

    testWidgets('tapping Front opens the front', (t) async {
      await _mount(t, repo: _Repo(card));
      await t.tap(find.byKey(const Key('health-card-view-front')));
      await t.pumpAndSettle();
      expect(find.byType(HealthCardShowScreen), findsOneWidget);
      expect(find.text('Front'), findsOneWidget);
    });

    testWidgets('a side with no photo does not open', (t) async {
      await _mount(
        t,
        repo: _Repo(const HealthCard(number: '1', frontImage: _photo)),
      );
      await t.tap(find.byKey(const Key('health-card-view-back')));
      await t.pumpAndSettle();
      expect(find.byType(HealthCardShowScreen), findsNothing);
    });
  });
}
