import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricResult {
  final bool success;
  final String? message;

  BiometricResult({required this.success, this.message});
}

class BiometricService {
  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<bool> isBiometricAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final canAuthenticate = canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) return false;

      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on PlatformException {
      return [];
    }
  }

  Future<BiometricResult> authenticate({
    required String reason,
  }) async {
    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        return BiometricResult(success: true);
      } else {
        return BiometricResult(
          success: false,
          message: 'Authentication cancelled',
        );
      }
    } on PlatformException catch (e) {
      String message;
      switch (e.code) {
        case 'NotAvailable':
          message = 'Biometric authentication is not available';
          break;
        case 'NotEnrolled':
          message = 'No biometrics enrolled on this device';
          break;
        case 'LockedOut':
          message = 'Too many attempts. Please try again later';
          break;
        case 'PermanentlyLockedOut':
          message = 'Biometrics permanently locked. Use device passcode';
          break;
        default:
          message = 'Authentication failed: ${e.message}';
      }
      return BiometricResult(success: false, message: message);
    }
  }
}
