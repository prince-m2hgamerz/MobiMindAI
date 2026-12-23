import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/models/device_profile.dart';

/// Reads real hardware facts from Android via a small platform channel.
///
/// On unsupported hosts (desktop/iOS before native integration) it returns an
/// explicitly unsupported profile instead of inventing device data.
class DeviceService {
  DeviceService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('in.m2hwebsolution.mobimind/device');

  final MethodChannel _channel;

  Future<DeviceProfile> readProfile() async {
    if (!Platform.isAndroid) {
      return DeviceProfile.unsupported();
    }
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getDeviceProfile',
      );
      if (result == null) return DeviceProfile.unsupported();
      return DeviceProfile.fromMap(result);
    } on MissingPluginException {
      return DeviceProfile.unsupported();
    } on PlatformException {
      return DeviceProfile.unsupported();
    }
  }
}
