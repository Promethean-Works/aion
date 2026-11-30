import '../../../features/library/domain/emulator_entry.dart';
import 'emulator_platform.dart';
import 'install_state.dart';

/// Detects and (from part 3) launches one kind of emulator.
abstract interface class EmulatorAdapter {
  Future<InstallState> detect(EmulatorEntry entry);
}

/// Installed when any of the entry's package names is installed.
class PackageEmulatorAdapter implements EmulatorAdapter {
  const PackageEmulatorAdapter(this._platform);

  final EmulatorPlatform _platform;

  @override
  Future<InstallState> detect(EmulatorEntry entry) async {
    for (final name in entry.packageNames) {
      if (await _platform.isPackageInstalled(name)) {
        return InstallState.installed;
      }
    }
    return InstallState.notInstalled;
  }
}
