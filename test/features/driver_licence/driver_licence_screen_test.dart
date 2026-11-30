import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/data/vault/vault_session.dart';
import 'package:hmm_console/core/data/vault/vault_store.dart';
import 'package:hmm_console/features/driver_licence/data/i_driver_licence_repository.dart';
import 'package:hmm_console/features/driver_licence/domain/driver_licence.dart';
import 'package:hmm_console/features/driver_licence/presentation/screens/driver_licence_screen.dart';
import 'package:hmm_console/features/driver_licence/presentation/screens/licence_show_screen.dart';
import 'package:hmm_console/features/driver_licence/presentation/widgets/vault_locked_notice.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

const front = VaultRef(
  path: 'attachments/note-1/sensitive/front.jpg',
  contentType: 'image/jpeg',
  byteSize: 100,
  sensitive: true,
);
const back = VaultRef(
  path: 'attachments/note-1/sensitive/back.jpg',
  contentType: 'image/jpeg',
  byteSize: 100,
  sensitive: true,
);

class _StubVault extends VaultSessionController {
  _StubVault(this._status);
  final VaultStatus _status;
  @override
  VaultStatus build() => _status;
  @override
  Future<void> refresh() async => state = _status;
}

/// Mirrors the real controller: build() cannot await, so it starts `locked`
/// and only refresh() reveals that the vault is actually open.
class _NeedsRefreshVault extends VaultSessionController {
  static int refreshes = 0;
  @override
  VaultStatus build() => VaultStatus.locked;
  @override
  Future<void> refresh() async {
    refreshes++;
    state = VaultStatus.unlocked;
  }
}

class _ThrowingRepo implements IDriverLicenceRepository {
  @override
  Future<DriverLicence?> getLicence() async =>
      throw UnimplementedError('driver licence has no cloudApi repository');
  @override
  Future<int?> noteId() async => null;
  @override
  Future<DriverLicence> saveLicence(DriverLicence l) async =>
      throw UnimplementedError();
}

/// Never completes its read: the slow cloudStorage path.
class _SlowRepo implements IDriverLicenceRepository {
  final _never = Completer<DriverLicence?>();
  @override
  Future<DriverLicence?> getLicence() => _never.future;
  @override
  Future<int?> noteId() async => 1;
  @override
  Future<DriverLicence> saveLicence(DriverLicence l) async => l;
}

class _FakeRepo implements IDriverLicenceRepository {
  _FakeRepo([this._stored]);
  final DriverLicence? _stored;
  @override
  Future<DriverLicence?> getLicence() async => _stored;
  @override
  Future<int?> noteId() async => _stored == null ? null : 1;
  @override
  Future<DriverLicence> saveLicence(DriverLicence licence) async => licence;
}

class _Store implements IVaultStore {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Future<void> _pump(
  WidgetTester tester,
  IDriverLicenceRepository repo, {
  VaultStatus vault = VaultStatus.unlocked,
  VaultSessionController Function()? vaultController,
}) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        driverLicenceRepositoryModeProvider.overrideWithValue(repo),
        vaultSessionProvider.overrideWith(
          vaultController ?? () => _StubVault(vault),
        ),
        vaultStoreProvider.overrideWith((ref) async => _Store()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DriverLicenceScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('no licence yet offers to add one', (t) async {
    await _pump(t, _FakeRepo());
    expect(find.byKey(const Key('licence-add')), findsOneWidget);
    expect(find.byKey(const Key('licence-edit')), findsNothing);
  });

  testWidgets('a read still in flight does NOT claim there is no licence', (
    t,
  ) async {
    await _pump(t, _SlowRepo());
    expect(find.byKey(const Key('licence-loading')), findsOneWidget);
    expect(find.byKey(const Key('licence-add')), findsNothing);
  });

  testWidgets('a failed read says so, instead of claiming nothing is saved', (
    t,
  ) async {
    await _pump(t, _ThrowingRepo());
    expect(find.byKey(const Key('licence-load-failed')), findsOneWidget);
    expect(find.byKey(const Key('licence-add')), findsNothing);
  });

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
    await _pump(
      t,
      _FakeRepo(
        const DriverLicence(
          number: 'A1234-56789-01234',
          licenceClass: 'G',
          jurisdiction: 'Ontario',
        ),
      ),
    );
    expect(find.text('•••••-•••••-••234'), findsOneWidget);
    expect(find.text('G'), findsOneWidget);
    expect(find.text('Ontario'), findsOneWidget);
    await t.tap(find.byKey(const Key('licence-copy-number')));
    await t.pump();
    expect(copied, 'A1234-56789-01234');
    expect(find.byKey(const Key('licence-renew')), findsOneWidget);
    expect(find.byKey(const Key('licence-edit')), findsOneWidget);
  });

  testWidgets('a past expiry reads Expired', (t) async {
    final past = DateUtils.dateOnly(
      DateTime.now(),
    ).subtract(const Duration(days: 3));
    await _pump(t, _FakeRepo(DriverLicence(number: '1', expiryDate: past)));
    expect(find.textContaining('Expired'), findsOneWidget);
  });

  testWidgets('a locked vault explains itself once, with a working Unlock', (
    t,
  ) async {
    await _pump(
      t,
      _FakeRepo(const DriverLicence(number: '1', frontImage: front)),
      vault: VaultStatus.locked,
    );
    expect(find.byType(VaultLockedNotice), findsOneWidget);
    expect(find.byKey(const Key('licenceUnlockButton')), findsOneWidget);
  });

  testWidgets('the screen resolves the real vault state on entry', (t) async {
    _NeedsRefreshVault.refreshes = 0;
    await _pump(
      t,
      _FakeRepo(const DriverLicence(number: '1', frontImage: front)),
      vaultController: _NeedsRefreshVault.new,
    );
    expect(_NeedsRefreshVault.refreshes, greaterThan(0));
    expect(find.byType(VaultLockedNotice), findsNothing);
  });

  testWidgets('tapping the back photo opens it full screen on the back', (
    t,
  ) async {
    await _pump(
      t,
      _FakeRepo(
        const DriverLicence(number: '1', frontImage: front, backImage: back),
      ),
    );
    await t.tap(find.byKey(const Key('licence-view-back')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(LicenceShowScreen), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
  });
}
