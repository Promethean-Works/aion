import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Extracts zipped ROMs into a managed cache folder before launch.
/// Only `.zip` is supported (the `archive` package has no 7z decoder).
class ArchiveExtractionService {
  static const supported = {'.zip'};
  static const unsupported = {'.7z', '.rar'};

  bool needsExtraction(String path, List<String> systemExtensions) {
    final ext = p.extension(path).toLowerCase();
    return (supported.contains(ext) || unsupported.contains(ext)) &&
        !systemExtensions.contains(ext);
  }

  /// Returns the extracted image path (first file whose extension is in [wanted]).
  Future<String> extract(String zipPath, List<String> wanted) async {
    final ext = p.extension(zipPath).toLowerCase();
    if (unsupported.contains(ext)) {
      throw UnsupportedError(
        '$ext archives are not supported; extract manually or use a .zip.',
      );
    }
    final cache = await getApplicationCacheDirectory();
    final outDir = Directory(
      p.join(cache.path, 'extracted', p.basenameWithoutExtension(zipPath)),
    );
    if (!await outDir.exists()) await outDir.create(recursive: true);

    final marker = File(p.join(outDir.path, '.done'));
    if (!await marker.exists()) {
      await extractFileToDisk(zipPath, outDir.path);
      await marker.writeAsString(DateTime.now().toIso8601String());
    }
    await for (final e in outDir.list(recursive: true)) {
      if (e is File && wanted.contains(p.extension(e.path).toLowerCase()))
        return e.path;
    }
    throw StateError(
      'No supported image (${wanted.join(', ')}) found inside ${p.basename(zipPath)}.',
    );
  }

  Future<void> clearCache() async {
    final cache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(cache.path, 'extracted'));
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
