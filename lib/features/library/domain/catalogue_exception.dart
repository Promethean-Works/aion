/// Thrown when the catalogue JSON is malformed. [path] points at the
/// offending value, e.g. `systems[2].emulators[0].kind`.
class CatalogueFormatException implements Exception {
  const CatalogueFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'CatalogueFormatException: $path: $message';
}
