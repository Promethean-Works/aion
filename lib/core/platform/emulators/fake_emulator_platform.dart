import 'emulator_platform.dart';
import 'intent_spec.dart';

/// Test double: a fixed set of installed package names; records started
/// intents. Set [startError] to make [startIntent] throw.
class FakeEmulatorPlatform implements EmulatorPlatform {
  FakeEmulatorPlatform([Set<String> installed = const {}])
    : installed = {...installed};

  final Set<String> installed;
  final List<IntentSpec> started = [];
  Object? startError;

  @override
  Future<bool> isPackageInstalled(String packageName) async =>
      installed.contains(packageName);

  @override
  Future<void> startIntent(IntentSpec intent) async {
    if (startError != null) throw startError!;
    started.add(intent);
  }
}
