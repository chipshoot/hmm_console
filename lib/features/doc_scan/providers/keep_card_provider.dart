import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-only preference key; not synced.
const kKeepCardPrefKey = 'docScan.keepCard';

/// "Keep card" on the insurance policy form: attach the scanned pink slip
/// photo to the policy. Default on, remembered per device.
class KeepCardNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.keepAlive();
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state = prefs.getBool(kKeepCardPrefKey) ?? true;
  }

  Future<void> set(bool v) async {
    state = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kKeepCardPrefKey, v);
  }
}

final keepCardProvider = NotifierProvider<KeepCardNotifier, bool>(
  KeepCardNotifier.new,
);
