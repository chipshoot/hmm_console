// Protected photos unlock with Face ID / fingerprint only; a failure goes
// back to the app (which shows its vault PIN), never the device passcode.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/vault/biometric_gate.dart';
import 'package:local_auth/local_auth.dart';

class _RecordingAuth extends LocalAuthentication {
  _RecordingAuth({this.result = true, this.throws = false});
  final bool result;
  final bool throws;
  String? reason;
  AuthenticationOptions? options;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    reason = localizedReason;
    this.options = options;
    if (throws) throw Exception('not enrolled');
    return result;
  }
}

void main() {
  test('asks for biometrics only, with the reason', () async {
    final auth = _RecordingAuth();
    final ok = await LocalAuthBiometricGate(
      auth,
      'Unlock your protected photos',
    ).authenticate();
    expect(ok, isTrue);
    expect(auth.options!.biometricOnly, isTrue);
    expect(auth.reason, 'Unlock your protected photos');
  });

  test('a failure or error resolves false so the PIN dialog shows', () async {
    expect(
      await LocalAuthBiometricGate(
        _RecordingAuth(result: false),
      ).authenticate(),
      isFalse,
    );
    expect(
      await LocalAuthBiometricGate(_RecordingAuth(throws: true)).authenticate(),
      isFalse,
    );
  });

  test('the iOS app declares why it uses Face ID', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      RegExp(
        r'<key>NSFaceIDUsageDescription</key>\s*<string>Hmm uses Face ID to '
        r"unlock your protected photos, such as your driver's licence and "
        r'health card\.</string>',
      ).hasMatch(plist),
      isTrue,
    );
  });
}
