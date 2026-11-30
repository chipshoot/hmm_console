import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
import 'package:hmm_console/core/navigation/driver_licence_routes.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/driver_licence_type.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/features/driver_licence/data/i_driver_licence_repository.dart';
import 'package:hmm_console/features/driver_licence/domain/driver_licence.dart';
import 'package:hmm_console/features/driver_licence/presentation/screens/driver_licence_edit_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);
PickedImageBytes _page(String n) =>
    PickedImageBytes(bytes: _png, originalName: n, contentType: 'image/png');

const _oldFront = VaultRef(
  path: 'notes/1/sensitive/old-front.png',
  contentType: 'image/png',
  byteSize: 3,
  sensitive: true,
);

class _Repo implements IDriverLicenceRepository {
  _Repo(this.licence, {this.failSave = false});
  DriverLicence? licence;
  final bool failSave;
  @override
  Future<DriverLicence?> getLicence() async => licence;
  @override
  Future<DriverLicence> saveLicence(DriverLicence l) async {
    if (failSave) throw StateError('disk full');
    return licence = l;
  }

  @override
  Future<int?> noteId() async => 1;
}

class _Vault extends VaultSessionController {
  @override
  VaultStatus build() => VaultStatus.unlocked;
  @override
  Future<void> refresh() async => state = VaultStatus.unlocked;
}

class _Scanner implements DocumentScanner {
  int scans = 0;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<PickedImageBytes>> scan() async => [_page('page${scans++}.png')];
}

/// Returns the next draft on each scan (the last one repeats).
class _Pipeline implements ScanPipeline {
  _Pipeline(this.drafts, {this.fail = false});
  final List<LicenceDraft> drafts;
  final bool fail;
  int runs = 0;
  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async {
    if (fail) throw StateError('text recognizer crashed');
    final d = drafts[runs < drafts.length ? runs : drafts.length - 1];
    runs++;
    return ScanChecked(draft: d, via: ReaderKind.onDevice) as ScanOutcome<D>;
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

Future<void> _mount(
  WidgetTester t, {
  required _Repo repo,
  List<LicenceDraft> drafts = const [LicenceDraft()],
  String location = '/licence/edit',
  _Store? store,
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
      ...driverLicenceRoutes,
    ],
  );
  final overrides = <Override>[
    driverLicenceRepositoryModeProvider.overrideWithValue(repo),
    vaultSessionProvider.overrideWith(_Vault.new),
    documentScannerProvider.overrideWithValue(_Scanner()),
    scanPipelineProvider.overrideWithValue(_Pipeline(drafts, fail: failScan)),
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
}

String _fieldText(WidgetTester t, String field) => t
    .widget<TextField>(find.byKey(Key('licence-field-$field')))
    .controller!
    .text;

void main() {
  testWidgets('routes: /licence/edit, and ?renew=1 renews', (t) async {
    await _mount(t, repo: _Repo(null));
    expect(
      t
          .widget<DriverLicenceEditScreen>(find.byType(DriverLicenceEditScreen))
          .renew,
      isFalse,
    );
    await _mount(t, repo: _Repo(null), location: '/licence/edit?renew=1');
    expect(
      t
          .widget<DriverLicenceEditScreen>(find.byType(DriverLicenceEditScreen))
          .renew,
      isTrue,
    );
  });

  testWidgets('scanning the back fills the number from its barcode', (t) async {
    await _mount(
      t,
      repo: _Repo(null),
      drafts: const [LicenceDraft(number: 'A1234-56789-01234')],
    );
    await t.tap(find.byKey(const Key('licence-photo-back')));
    await t.pumpAndSettle();
    expect(_fieldText(t, 'number'), 'A1234-56789-01234');
    expect(find.text('Filled 1 fields from the licence'), findsOneWidget);
  });

  testWidgets('back first, then a front with another number: the barcode '
      'number stays and the dates fill', (t) async {
    await _mount(
      t,
      repo: _Repo(null),
      drafts: [
        const LicenceDraft(number: 'A1234-56789-01234'),
        LicenceDraft(
          number: 'B9999-99999-99999',
          licenceClass: 'G',
          expiryDate: DateTime(2030, 3, 12),
        ),
      ],
    );
    await t.tap(find.byKey(const Key('licence-photo-back')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('licence-photo-front')));
    await t.pumpAndSettle();
    expect(_fieldText(t, 'number'), 'A1234-56789-01234');
    expect(_fieldText(t, 'licenceClass'), 'G');
    expect(find.text('Mar 12, 2030'), findsOneWidget);
  });

  testWidgets('renewing with no dates read: kept, marked, warned, saved', (
    t,
  ) async {
    final repo = _Repo(
      DriverLicence(
        number: 'A1234-56789-01234',
        expiryDate: DateTime(2025, 3, 12),
        frontImage: _oldFront,
      ),
    );
    final store = _Store();
    await _mount(
      t,
      repo: repo,
      drafts: const [LicenceDraft(licenceClass: 'G')],
      location: '/licence/edit?renew=1',
      store: store,
    );
    await t.tap(find.byKey(const Key('licence-photo-front')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const Key('licence-not-read-expiryDate')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('licence-expiry-unchanged-warning')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('licence-save')));
    await t.pumpAndSettle();
    expect(repo.licence!.expiryDate, DateTime(2025, 3, 12));
    expect(repo.licence!.licenceClass, 'G');
    expect(repo.licence!.frontImage!.path, 'notes/1/sensitive/page0.png');
    expect(store.deleted, [_oldFront.path]);
  });

  testWidgets('removing a photo and saving deletes its file', (t) async {
    final repo = _Repo(const DriverLicence(number: '1', frontImage: _oldFront));
    final store = _Store();
    await _mount(t, repo: repo, store: store);
    await t.tap(find.byKey(const Key('licence-remove-front')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('licence-save')));
    await t.pumpAndSettle();
    expect(repo.licence!.frontImage, isNull);
    expect(store.deleted, [_oldFront.path]);
  });

  testWidgets('a failed save says so', (t) async {
    await _mount(
      t,
      repo: _Repo(const DriverLicence(number: '1'), failSave: true),
    );
    await t.tap(find.byKey(const Key('licence-save')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't save the licence"), findsOneWidget);
  });

  testWidgets('a scan that fails says so', (t) async {
    await _mount(t, repo: _Repo(null), failScan: true);
    await t.tap(find.byKey(const Key('licence-photo-front')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't read the licence"), findsOneWidget);
  });

  group('review fixes', () {
    const barcode = LicenceDraft(
      number: 'A1234-56789-01234',
      draftSource: DraftSource.machineReadable,
    );

    testWidgets('front first, then back: the barcode number replaces the '
        "front text's number", (t) async {
      await _mount(
        t,
        repo: _Repo(null),
        drafts: const [
          LicenceDraft(number: 'A1234-56789-07234', licenceClass: 'G'),
          barcode,
        ],
      );
      await t.tap(find.byKey(const Key('licence-photo-front')));
      await t.pumpAndSettle();
      expect(_fieldText(t, 'number'), 'A1234-56789-07234');
      await t.tap(find.byKey(const Key('licence-photo-back')));
      await t.pumpAndSettle();
      expect(_fieldText(t, 'number'), 'A1234-56789-01234');
      expect(_fieldText(t, 'licenceClass'), 'G');
    });

    testWidgets('renewing: a later scan does not undo a hand fix', (t) async {
      await _mount(
        t,
        repo: _Repo(const DriverLicence(licenceClass: 'G2')),
        drafts: const [
          LicenceDraft(licenceClass: 'G1'),
          barcode,
        ],
        location: '/licence/edit?renew=1',
      );
      await t.tap(find.byKey(const Key('licence-photo-front')));
      await t.pumpAndSettle();
      expect(_fieldText(t, 'licenceClass'), 'G1');
      await t.enterText(
        find.byKey(const Key('licence-field-licenceClass')),
        'G',
      );
      await t.tap(find.byKey(const Key('licence-photo-back')));
      await t.pumpAndSettle();
      expect(_fieldText(t, 'licenceClass'), 'G');
      expect(_fieldText(t, 'number'), 'A1234-56789-01234');
    });

    testWidgets('saving without changes leaves untouched fields as saved', (
      t,
    ) async {
      final repo = _Repo(
        const DriverLicence(number: '1', licenceClass: 'Class 5'),
      );
      await _mount(t, repo: repo);
      await t.tap(find.byKey(const Key('licence-save')));
      await t.pumpAndSettle();
      expect(repo.licence!.licenceClass, 'Class 5');
      expect(repo.licence!.jurisdiction, isNull);
    });

    testWidgets('a new licence starts with Ontario', (t) async {
      await _mount(t, repo: _Repo(null));
      expect(_fieldText(t, 'jurisdiction'), 'Ontario');
    });
  });
}
