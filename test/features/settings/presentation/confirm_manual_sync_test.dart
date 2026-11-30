// "Sync now" checks the sync state before asking anything about the
// network: while a sync is already running there is nothing to confirm.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/sync/sync_controller.dart';
import 'package:hmm_console/core/data/sync/sync_models.dart';
import 'package:hmm_console/features/settings/presentation/widgets/sync_status_card.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('while a sync is running, Sync now asks nothing and says so', (
    tester,
  ) async {
    final pending = Completer<SyncResult>();
    final controller = SyncController(syncAction: () => pending.future);
    addTearDown(controller.dispose);
    unawaited(controller.triggerManualSync());
    expect(controller.status.isSyncing, isTrue);

    bool? proceed;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [syncControllerProvider.overrideWithValue(controller)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async =>
                    proceed = await confirmManualSyncIfOnCellular(context, ref),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(proceed, isFalse);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Already syncing'), findsOneWidget);
    pending.complete(
      SyncResult(
        pulledNotes: 0,
        pulledAttachments: 0,
        pushedNotes: 0,
        pushedAttachments: 0,
        completedAt: DateTime.utc(2026),
      ),
    );
  });
}
