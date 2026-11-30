import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'emulator_adapter.dart';
import 'emulator_platform.dart';
import 'method_channel_emulator_platform.dart';

final emulatorPlatformProvider = Provider<EmulatorPlatform>(
  (ref) => MethodChannelEmulatorPlatform(),
);

final emulatorAdapterProvider = Provider<EmulatorAdapter>(
  (ref) => PackageEmulatorAdapter(ref.watch(emulatorPlatformProvider)),
);
