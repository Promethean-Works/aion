import '../host_access.dart';
import '../library_source.dart';
import '../sqlite_snapshot.dart';

/// Games installed through the itch.io desktop app, read from its database
/// (`butler.db`, a SQLite file). Only a temporary copy is opened.
///
/// The table and column names come from butler's published Go models and
/// community tools, not from a schema specification, so the layout is checked
/// before reading: an unexpected layout throws and the sync leaves the stored
/// games alone instead of marking them uninstalled.
class ItchSource implements LibrarySource {
  ItchSource(this.host, {SnapshotOpener? openSnapshot})
    : _open = openSnapshot ?? openSqliteSnapshot;
  final HostAccess host;
  final SnapshotOpener _open;

  static const sourceId = 'itch';

  /// Classifications that are games; itch also lists tools, assets, etc.
  static const gameClassifications = {'game', 'game_mod'};

  @override
  String get id => sourceId;
  @override
  String get displayName => 'itch.io';
  @override
  bool get isSupported => host.isWindows || host.isMac || host.isLinux;

  /// Where butler.db lives, most likely first.
  List<String> get databaseCandidates {
    final env = host.env;
    final join = host.path.join;
    if (host.isWindows) {
      final appData = env['APPDATA'] ?? join(host.home, 'AppData', 'Roaming');
      return [join(appData, 'itch', 'db', 'butler.db')];
    }
    if (host.isMac) {
      return ['${host.home}/Library/Application Support/itch/db/butler.db'];
    }
    final config = env['XDG_CONFIG_HOME'] ?? '${host.home}/.config';
    return [
      '$config/itch/db/butler.db',
      '${host.home}/.var/app/io.itch.itch/config/itch/db/butler.db',
    ];
  }

  @override
  Future<List<SourceEntry>> scan() async {
    final path = databaseCandidates
        .where(host.fileExists)
        .cast<String?>()
        .firstWhere((_) => true, orElse: () => null);
    if (path == null) return const []; // itch is not installed

    final db = await _open(path);
    try {
      final caves = await _columns(db, 'caves');
      if (caves.isEmpty) return const []; // nothing was ever installed
      final locations = await _columns(db, 'install_locations');
      final games = await _columns(db, 'games');
      _require('caves', caves, const [
        'id',
        'game_id',
        'install_location_id',
        'install_folder_name',
      ]);
      _require('install_locations', locations, const ['id', 'path']);
      _require('games', games, const ['id', 'title']);

      final rows = await db.select(_query(caves, games));
      return await _entries(
        rows,
        hasInstalledAt: caves.contains('installed_at'),
      );
    } finally {
      await db.close();
    }
  }

  Future<Set<String>> _columns(SqlSnapshot db, String table) async => {
    for (final row in await db.select('PRAGMA table_info($table)'))
      row['name'] as String,
  };

  static void _require(String table, Set<String> have, List<String> need) {
    final missing = need.where((c) => !have.contains(c)).toList();
    if (missing.isNotEmpty) {
      throw FormatException(
        'Unexpected itch database layout: $table lacks ${missing.join(', ')}',
      );
    }
  }

  static String _query(Set<String> caves, Set<String> games) {
    String opt(Set<String> cols, String alias, String column, String out) =>
        cols.contains(column) ? '$alias.$column AS $out' : 'NULL AS $out';
    return '''
SELECT c.game_id AS game_id,
       c.install_folder_name AS folder,
       l.path AS location_path,
       ${opt(caves, 'c', 'custom_install_folder', 'custom_folder')},
       ${opt(caves, 'c', 'installed_at', 'installed_at')},
       g.title AS title,
       ${opt(games, 'g', 'cover_url', 'cover_url')},
       ${opt(games, 'g', 'still_cover_url', 'still_cover_url')},
       ${opt(games, 'g', 'classification', 'classification')}
FROM caves c
LEFT JOIN install_locations l ON l.id = c.install_location_id
LEFT JOIN games g ON g.id = c.game_id''';
  }

  Future<List<SourceEntry>> _entries(
    List<Map<String, Object?>> rows, {
    required bool hasInstalledAt,
  }) async {
    final out = <SourceEntry>[];
    for (final r in rows) {
      final gameId = r['game_id'];
      final title = r['title'];
      if (gameId == null || title is! String || title.isEmpty) continue;

      final classification = r['classification'];
      if (classification is String &&
          classification.isNotEmpty &&
          !gameClassifications.contains(classification)) {
        continue;
      }
      // A cave row can exist while the download is still in progress.
      if (hasInstalledAt && r['installed_at'] == null) continue;

      final folder = _installFolder(r);
      if (folder != null && !await host.dirExists(folder)) continue;

      out.add(
        SourceEntry(
          sourceId: sourceId,
          externalId: '$gameId',
          title: title,
          systemId: sourceId,
          launchTarget: 'itch://install?game_id=$gameId&launch',
          coverUrl: _cover(r),
        ),
      );
    }
    return out;
  }

  String? _installFolder(Map<String, Object?> r) {
    final custom = r['custom_folder'];
    if (custom is String && custom.isNotEmpty) return custom;
    final base = r['location_path'];
    final name = r['folder'];
    if (base is String && name is String && base.isNotEmpty) {
      return host.path.join(base, name);
    }
    return null;
  }

  static Uri? _cover(Map<String, Object?> r) {
    for (final key in const ['still_cover_url', 'cover_url']) {
      final v = r[key];
      if (v is String && v.startsWith('http')) return Uri.tryParse(v);
    }
    return null;
  }

  @override
  Future<void> launch(SourceEntry entry) => host.open(entry.launchTarget);
}
