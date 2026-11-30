/// Derives a real file path from a SAF tree URI plus a relative path, for
/// emulators (RetroArch) that need a path instead of a content URI.
///
/// Only the external-storage provider maps to a path:
/// `primary:Roms` -> `/storage/emulated/0/Roms`, `1A2B-3C4D:Roms` ->
/// `/storage/1A2B-3C4D/Roms`. Returns null for any other provider or an
/// unparseable URI.
String? realPathFor(String treeUri, String relativePath) {
  final uri = Uri.tryParse(treeUri);
  if (uri == null ||
      uri.scheme != 'content' ||
      uri.host != 'com.externalstorage.documents' &&
          uri.host != 'com.android.externalstorage.documents') {
    return null;
  }
  final segments = uri.pathSegments; // already percent-decoded
  final treeIndex = segments.indexOf('tree');
  if (treeIndex < 0 || treeIndex + 1 >= segments.length) return null;
  final docId = segments[treeIndex + 1];
  final colon = docId.indexOf(':');
  if (colon < 0) return null;
  final volume = docId.substring(0, colon);
  final folder = docId.substring(colon + 1);
  if (volume.isEmpty) return null;

  final root = volume == 'primary' ? '/storage/emulated/0' : '/storage/$volume';
  return [
    root,
    if (folder.isNotEmpty) folder,
    if (relativePath.isNotEmpty) relativePath,
  ].join('/');
}
