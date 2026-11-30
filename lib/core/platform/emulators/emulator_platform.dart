import 'intent_spec.dart';

/// Android-specific emulator operations. Implemented over a platform channel
/// in production and faked in tests.
abstract interface class EmulatorPlatform {
  Future<bool> isPackageInstalled(String packageName);

  /// Starts [intent]. Throws if no activity can handle it.
  Future<void> startIntent(IntentSpec intent);
}
