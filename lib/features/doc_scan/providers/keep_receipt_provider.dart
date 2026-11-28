import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings/data/syncable_settings_repository.dart';
import '../../settings/providers/settings_bus_provider.dart';

/// "Keep receipt" switch (synced, default on). Same pattern as
/// GasLogSettingsNotifier: re-reads prefs when a sync pull ticks the bus.
class KeepReceiptNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(settingsBusProvider);
    ref.keepAlive();
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state =
        prefs.getBool(SyncableSettingsRepository.docScanKeepReceiptKey) ?? true;
  }

  Future<void> set(bool v) async {
    state = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(SyncableSettingsRepository.docScanKeepReceiptKey, v);
    await ref.read(syncableSettingsRepositoryProvider).bumpLastModified();
  }
}

final keepReceiptProvider = NotifierProvider<KeepReceiptNotifier, bool>(
  KeepReceiptNotifier.new,
);
