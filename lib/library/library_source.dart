/// One game or app a [LibrarySource] found, before it is stored.
class SourceEntry {
  /// Id of the producing source (`roms`, `android_apps`, `steam`, ...).
  final String sourceId;

  /// Stable id inside the source: ROM path, Android package, Steam app id.
  final String externalId;
  final String title;

  /// System tab it belongs to (`ps2`, ... or `pc` / `android` for non-ROMs).
  final String systemId;

  /// Remote artwork (e.g. the Steam CDN); null when there is none.
  final Uri? coverUrl;

  /// What starts the game: a URI (`steam://rungameid/1`) or an executable path.
  final String launchTarget;

  const SourceEntry({
    required this.sourceId,
    required this.externalId,
    required this.title,
    required this.systemId,
    required this.launchTarget,
    this.coverUrl,
  });
}

/// Anything that contributes games to the library.
///
/// Sources: `RomLibrarySource` (wraps the current ROM scanner),
/// `AndroidAppsSource`, then `SteamSource`, `EpicSource`, `GogSource`,
/// `GameNativeSource`. Detection reads local data only (no store login).
abstract interface class LibrarySource {
  String get id;
  String get displayName;

  /// False when this source can't run here (e.g. Steam on Android). The
  /// registry skips it and the UI never shows it.
  bool get isSupported;

  /// Installed / indexed entries. Must not throw for a missing store: return
  /// an empty list.
  Future<List<SourceEntry>> scan();

  /// Starts [entry]: the emulator path for ROMs, its `launchTarget` URI or
  /// executable for stores, an intent for Android apps.
  Future<void> launch(SourceEntry entry);
}
