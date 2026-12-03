/// How to start an emulator on one platform. Parsed from the per-platform
/// entries of `emulators.json` (see `docs/spec/08-cross-platform.md`).
sealed class LaunchSpec {
  /// Optional download page shown when the emulator isn't installed.
  final String? downloadUrl;
  const LaunchSpec({this.downloadUrl});
}

/// Android: an explicit intent, exactly what `EmulatorProfile` holds today.
class AndroidLaunchSpec extends LaunchSpec {
  final String packageName;
  final String intentAction;
  final bool useDataUri;
  final String? activity;
  final Map<String, dynamic> extras;

  const AndroidLaunchSpec({
    required this.packageName,
    required this.intentAction,
    this.useDataUri = false,
    this.activity,
    this.extras = const {},
    super.downloadUrl,
  });

  factory AndroidLaunchSpec.fromJson(Map<String, dynamic> j) =>
      AndroidLaunchSpec(
        packageName: j['packageName'] as String,
        intentAction: j['intentAction'] as String,
        useDataUri: j['useDataUri'] as bool? ?? false,
        activity: j['activity'] as String?,
        extras: Map<String, dynamic>.from(j['extras'] as Map? ?? {}),
        downloadUrl: j['downloadUrl'] as String?,
      );
}

/// Windows, Linux and macOS: spawn a process. Tokens `{file.path}` and
/// `{file.dir}` are substituted in [args]; each list item is one argv entry,
/// so paths with spaces need no quoting.
class DesktopLaunchSpec extends LaunchSpec {
  /// Executable file name looked up in [searchPaths] and then on `PATH`.
  final String executable;

  /// Extra folders to probe for [executable]. `~` and `%ENV%` are expanded.
  final List<String> searchPaths;

  /// Flatpak application id (Linux); preferred when installed.
  final String? flatpak;

  /// macOS bundle id or `.app` name, started through `open -a`.
  final String? macApp;
  final List<String> args;

  const DesktopLaunchSpec({
    required this.executable,
    this.searchPaths = const [],
    this.flatpak,
    this.macApp,
    this.args = const [],
    super.downloadUrl,
  });

  factory DesktopLaunchSpec.fromJson(Map<String, dynamic> j) =>
      DesktopLaunchSpec(
        executable: j['executable'] as String,
        searchPaths: List<String>.from(j['searchPaths'] as List? ?? const []),
        flatpak: j['flatpak'] as String?,
        macApp: j['macApp'] as String?,
        args: List<String>.from(j['args'] as List? ?? const []),
        downloadUrl: j['downloadUrl'] as String?,
      );
}

/// Platform keys accepted under `platforms` in `emulators.json`.
const launchPlatformKeys = {'android', 'windows', 'linux', 'macos'};

/// Parses an emulator entry into one [LaunchSpec] per platform.
///
/// Backward compatible: an entry without `platforms` is the legacy flat
/// Android format, so existing profiles keep working while they are migrated.
Map<String, LaunchSpec> parseLaunchSpecs(Map<String, dynamic> json) {
  final platforms = json['platforms'] as Map?;
  if (platforms == null) {
    return {'android': AndroidLaunchSpec.fromJson(json)};
  }
  return {
    for (final e in platforms.entries)
      if (launchPlatformKeys.contains(e.key))
        e.key as String: e.key == 'android'
            ? AndroidLaunchSpec.fromJson(
                Map<String, dynamic>.from(e.value as Map),
              )
            : DesktopLaunchSpec.fromJson(
                Map<String, dynamic>.from(e.value as Map),
              ),
  };
}
