import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/vault/vault_session.dart';
import 'package:hmm_console/core/data/vault/vault_store.dart';
import 'package:hmm_console/features/id_card/presentation/id_card_photo_thumbs.dart';
import 'package:hmm_console/features/id_card/presentation/id_card_scan_slot.dart';
import 'package:hmm_console/features/id_card/presentation/id_card_show_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

const _front = VaultRef(
  path: 'notes/1/sensitive/front.png',
  contentType: 'image/png',
  byteSize: 3,
  sensitive: true,
);
const _back = VaultRef(
  path: 'notes/1/sensitive/back.png',
  contentType: 'image/png',
  byteSize: 3,
  sensitive: true,
);

class _Vault extends VaultSessionController {
  @override
  VaultStatus build() => VaultStatus.unlocked;
  @override
  Future<void> refresh() async => state = VaultStatus.unlocked;
}

class _Store implements IVaultStore {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Future<void> _pump(WidgetTester t, Widget child) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        vaultSessionProvider.overrideWith(_Vault.new),
        vaultStoreProvider.overrideWith((ref) async => _Store()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('scan slot: tap scans, bin removes, no bin when empty', (
    t,
  ) async {
    var scans = 0, removes = 0;
    Widget slot({VaultRef? saved}) => Scaffold(
      body: IdCardScanSlot(
        keyPrefix: 'x',
        front: true,
        label: 'Front',
        removeTooltip: 'Remove photo',
        saved: saved,
        busy: false,
        onScan: () => scans++,
        onRemove: () => removes++,
      ),
    );
    await _pump(t, slot(saved: _front));
    await t.tap(find.byKey(const Key('x-photo-front')));
    await t.tap(find.byKey(const Key('x-remove-front')));
    expect((scans, removes), (1, 1));

    await _pump(t, slot());
    expect(find.byKey(const Key('x-remove-front')), findsNothing);
  });

  testWidgets('show screen: opens on the back, a tap flips, lines show', (
    t,
  ) async {
    await _pump(
      t,
      const IdCardShowScreen(
        keyPrefix: 'x',
        title: 'Card',
        frontLabel: 'Front',
        backLabel: 'Back',
        noPhotoLabel: 'No photo',
        front: _front,
        back: _back,
        showBackFirst: true,
        lines: ['N1', 'Expires Y'],
      ),
    );
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('N1'), findsOneWidget);
    expect(find.text('Expires Y'), findsOneWidget);
    await t.tap(find.byKey(const Key('x-show-image')));
    await t.pumpAndSettle();
    expect(find.text('Front'), findsOneWidget);
  });

  testWidgets('thumbs: a side with no photo does not open', (t) async {
    final opened = <bool>[];
    await _pump(
      t,
      Scaffold(
        body: IdCardPhotoThumbs(
          keyPrefix: 'x',
          frontLabel: 'Front',
          backLabel: 'Back',
          noPhotoLabel: 'No photo',
          front: _front,
          onOpen: opened.add,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('x-view-back')));
    await t.tap(find.byKey(const Key('x-view-front')));
    expect(opened, [true]);
  });
}
