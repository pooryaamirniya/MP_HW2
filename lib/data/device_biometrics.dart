import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DeviceBiometrics {
  DeviceBiometrics._();
  static const _channel = MethodChannel('campuslife/biometrics');

  static Future<bool> available() => _call('available');

  static Future<bool> authenticate(String title, String cancel) =>
      _call('authenticate', {'title': title, 'cancel': cancel});

  static Future<bool> _call(
    String method, [
    Map<String, String>? labels,
  ]) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>(method, labels) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
