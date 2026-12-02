import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../database/app_database.dart';

/// Persists scraped artwork and metadata inside the ROM root so it survives an
/// app reinstall (app-private storage is wiped on uninstall).
///
/// Layout under the ROM root:
/// - `<system dir>/media/covers/<rom basename>.jpg` — the same place
///   [RomScannerService] already reads covers from, so a rescan re-links them.
/// - `.aion/metadata.json` — year/developer/synopsis keyed by the ROM path
///   relative to the root, restored on scan.
///
/// Pure dart:io so it also works in the headless background isolate.
class LibraryMediaService {
  static const metadataDirName = '.aion';
  static const metadataFileName = 'metadata.json';
  static const rootSettingKey = 'root_rom_path';

  static const _defaultYear = 'Unknown';
  static const _defaultDeveloper = 'Unknown Studio';
  static const _defaultSynopsisPrefix = 'No synopsis available';

  /// Top-level system folder containing [filePath], or null if the file is not
  /// inside [root].
  static String? systemDir(String root, String filePath) {
    if (!p.isWithin(root, filePath)) return null;
    final first = p.split(p.relative(filePath, from: root)).first;
    return p.join(root, first);
  }

  /// Where the cover for [filePath] is stored, or null outside [root].
  static File? coverFile(String root, String filePath) {
    final sysDir = systemDir(root, filePath);
    if (sysDir == null) return null;
    return File(
      p.join(
        sysDir,
        'media',
        'covers',
        '${p.basenameWithoutExtension(filePath)}.jpg',
      ),
    );
  }

  /// Stable, install-independent key for a game.
  static String keyFor(String root, String filePath) =>
      p.posix.joinAll(p.split(p.relative(filePath, from: root)));

  static File _metadataFile(String root) =>
      File(p.join(root, metadataDirName, metadataFileName));

  /// Writes [bytes] as the cover for [filePath]. Returns the saved path, or
  /// null when it can't be written there (caller falls back to private
  /// storage).
  Future<String?> saveCover({
    required String root,
    required String filePath,
    required List<int> bytes,
  }) async {
    final file = coverFile(root, filePath);
    if (file == null) return null;
    try {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      return file.path;
    } on FileSystemException {
      return null;
    }
  }

  Future<Map<String, dynamic>> _read(String root) async {
    try {
      final file = _metadataFile(root);
      if (!await file.exists()) return {};
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  /// Records scraped metadata for one game. Best-effort: failures are ignored
  /// so a read-only root never breaks scraping.
  Future<void> saveMetadata({
    required String root,
    required String filePath,
    String? releaseYear,
    String? developer,
    String? synopsis,
  }) async {
    if (!p.isWithin(root, filePath)) return;
    try {
      final data = await _read(root);
      final entry = Map<String, dynamic>.from(
        (data[keyFor(root, filePath)] as Map?) ?? const {},
      );
      if (releaseYear != null) entry['year'] = releaseYear;
      if (developer != null) entry['developer'] = developer;
      if (synopsis != null) entry['synopsis'] = synopsis;
      data[keyFor(root, filePath)] = entry;

      final file = _metadataFile(root);
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(data));
      await tmp.rename(file.path);
    } on FileSystemException {
      // Read-only root; metadata just won't be portable.
    }
  }

  /// Restores saved metadata onto games that still have placeholder values.
  /// Returns the number of games updated.
  Future<int> restoreMetadata({
    required String root,
    required AppDatabase database,
  }) async {
    final data = await _read(root);
    if (data.isEmpty) return 0;

    var restored = 0;
    final games = await database.watchAllGames().first;
    for (final game in games) {
      if (!p.isWithin(root, game.filePath)) continue;
      final raw = data[keyFor(root, game.filePath)];
      if (raw is! Map) continue;

      final year = raw['year'] as String?;
      final developer = raw['developer'] as String?;
      final synopsis = raw['synopsis'] as String?;
      final needsYear = game.releaseYear == _defaultYear && year != null;
      final needsDev = game.developer == _defaultDeveloper && developer != null;
      final needsSynopsis =
          game.synopsis.startsWith(_defaultSynopsisPrefix) && synopsis != null;
      if (!needsYear && !needsDev && !needsSynopsis) continue;

      await database.updateScrapedMetadata(
        gameId: game.id,
        releaseYear: needsYear ? year : null,
        developer: needsDev ? developer : null,
        synopsis: needsSynopsis ? synopsis : null,
      );
      restored++;
    }
    return restored;
  }
}
