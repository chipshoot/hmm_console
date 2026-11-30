// Thin, fakeable wrapper over local_auth so the vault session controller
// can be unit-tested headlessly without a real platform channel.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../i18n/app_localizations_now.dart';

/// Gate in front of the platform biometric/passcode check. authenticate()
/// resolves true only on a successful check; any failure, cancellation, or
/// unavailability resolves false — it never throws.
abstract interface class BiometricGate {
  Future<bool> authenticate();
}

/// Biometrics only (Face ID / fingerprint): a failed or cancelled check
/// returns false, and the caller shows the app's own vault PIN dialog. The
/// device passcode is never offered in its place.
class LocalAuthBiometricGate implements BiometricGate {
  LocalAuthBiometricGate([
    LocalAuthentication? auth,
    this.reason = 'Unlock your protected photos',
  ]) : _auth = auth ?? LocalAuthentication();
  final LocalAuthentication _auth;

  /// Shown in the system prompt.
  final String reason;

  @override
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (_) {
      return false; // unavailable / not enrolled / cancelled → not authenticated
    }
  }
}

final biometricGateProvider = Provider<BiometricGate>(
  (ref) => LocalAuthBiometricGate(
    null,
    ref.watch(appLocalizationsNowProvider).vaultBiometricReason,
  ),
);
