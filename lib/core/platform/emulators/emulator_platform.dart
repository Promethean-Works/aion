/// Android-specific emulator queries. Implemented over a platform channel in
/// production and faked in tests.
abstract interface class EmulatorPlatform {
  Future<bool> isPackageInstalled(String packageName);
}
