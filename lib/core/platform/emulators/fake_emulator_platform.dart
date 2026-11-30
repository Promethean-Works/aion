import 'emulator_platform.dart';

/// Test double: a fixed set of installed package names.
class FakeEmulatorPlatform implements EmulatorPlatform {
  FakeEmulatorPlatform([Set<String> installed = const {}])
    : installed = {...installed};

  final Set<String> installed;

  @override
  Future<bool> isPackageInstalled(String packageName) async =>
      installed.contains(packageName);
}
