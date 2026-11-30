/// A file found under a granted folder.
class SafFile {
  const SafFile({required this.uri, required this.relativePath});

  /// `content://` document URI.
  final String uri;

  /// Path below the granted folder, `/`-separated, e.g. `NES/mario.nes`.
  final String relativePath;

  String get name => relativePath.split('/').last;
}

/// Storage Access Framework operations. Implemented over a platform channel
/// in production and faked in tests.
abstract interface class SafPlatform {
  /// Shows the system folder picker and persists read access. Returns the
  /// tree URI, or null if the user cancelled.
  Future<String?> pickFolder();

  /// Tree URIs the app still holds a persisted grant for.
  Future<List<String>> grantedFolders();

  /// Lists every file below [treeUri], recursively.
  Future<List<SafFile>> listFiles(String treeUri);
}
