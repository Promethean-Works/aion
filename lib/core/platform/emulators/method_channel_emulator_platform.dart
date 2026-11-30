import 'package:flutter/services.dart';

import 'emulator_platform.dart';
import 'intent_spec.dart';

const emulatorChannelName = 'works.promethean.aion/emulators';

class MethodChannelEmulatorPlatform implements EmulatorPlatform {
  MethodChannelEmulatorPlatform([
    this._channel = const MethodChannel(emulatorChannelName),
  ]);

  final MethodChannel _channel;

  @override
  Future<bool> isPackageInstalled(String packageName) async {
    final result = await _channel.invokeMethod<bool>('isPackageInstalled', {
      'packageName': packageName,
    });
    return result ?? false;
  }

  @override
  Future<void> startIntent(IntentSpec intent) =>
      _channel.invokeMethod<void>('startIntent', intent.toMap());
}
