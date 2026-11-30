/// A game to launch. [path] is a real file path (RetroArch needs one);
/// [contentUri] is a SAF `content://` URI, when the library has one.
class GameRef {
  const GameRef({required this.systemId, required this.path, this.contentUri});

  final String systemId;
  final String path;
  final String? contentUri;
}
