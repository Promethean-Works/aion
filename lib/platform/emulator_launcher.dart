import '../database/app_database.dart';
import '../models/config_models.dart';

/// What the UI asks the platform to start. The caller has already resolved
/// the emulator (see `resolveEmulatorFor`) and records the launch afterwards.
class LaunchRequest {
  final String filePath;
  final EmulatorProfile emulator;

  /// Extensions of the game's system, used to decide on archive extraction.
  final List<String> systemExtensions;

  const LaunchRequest({
    required this.filePath,
    required this.emulator,
    this.systemExtensions = const [],
  });
}

/// Platform seam for everything that touches an installed emulator.
///
/// - Android: intents + `installed_apps` (today's
///   `AndroidEmulatorLauncherService`, including the RetroArch staging).
/// - Desktop: locate the executable, spawn it with `Process.start`.
abstract interface class EmulatorLauncher {
  /// Platform key used in `emulators.json` (`android`, `windows`, ...).
  String get platformKey;

  /// Emulator id -> installed. Profiles without a spec for this platform are
  /// reported as `false` and should be hidden by the UI.
  Future<Map<String, bool>> checkInstalled(List<EmulatorProfile> emulators);

  Future<void> openInstallPage(EmulatorProfile emulator);

  /// Starts the game. Throws if the emulator can't be found or started.
  Future<void> launch(LaunchRequest request);
}

/// Picks the emulator: per-game override, else the system's default.
///
/// [emulators] should already be limited to the current platform (see
/// `emulatorsForPlatform`). If the chosen emulator isn't in that list, for
/// example because it has no launch spec here, falls back to the first
/// emulator that supports the system. Null only when none does.
/// Pure logic, moved out of the Android service so every platform shares it.
EmulatorProfile? resolveEmulatorFor({
  required String systemId,
  required String? overrideId,
  required List<SystemConfig> systems,
  required List<EmulatorProfile> emulators,
}) {
  var id = overrideId;
  if (id == null) {
    for (final s in systems) {
      if (s.id == systemId) id = s.defaultEmulatorId;
    }
  }
  for (final e in emulators) {
    if (e.id == id) return e;
  }
  for (final e in emulators) {
    if (e.systemIds.contains(systemId)) return e;
  }
  return null;
}

/// Profiles that can run on [platformKey]; the rest are hidden from pickers.
List<EmulatorProfile> emulatorsForPlatform(
  List<EmulatorProfile> emulators,
  String platformKey,
) => [
  for (final e in emulators)
    if (e.isAvailableOn(platformKey)) e,
];

/// Game-level helpers shared by every launcher.
extension GameLaunching on EmulatorLauncher {
  /// The emulator for [game]: its override, else the system default, else the
  /// first available one for the system (see [resolveEmulatorFor]).
  EmulatorProfile? resolveEmulator({
    required Game game,
    required List<SystemConfig> systems,
    required List<EmulatorProfile> emulators,
  }) => resolveEmulatorFor(
    systemId: game.systemId,
    overrideId: game.emulatorOverrideId,
    systems: systems,
    emulators: emulators,
  );

  /// Starts [game] in [emulator], then records the launch.
  Future<void> launchGame({
    required Game game,
    required EmulatorProfile emulator,
    required AppDatabase database,
    List<String> systemExtensions = const [],
  }) async {
    await launch(
      LaunchRequest(
        filePath: game.filePath,
        emulator: emulator,
        systemExtensions: systemExtensions,
      ),
    );
    await database.recordGameLaunch(game.id, game.playCount);
  }
}
