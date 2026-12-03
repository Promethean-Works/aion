import '../host_access.dart';
import '../library_source.dart';
import '../vdf.dart';

/// Installed Steam games, read from the launcher's own files (no login):
/// `libraryfolders.vdf` lists the library folders and every
/// `steamapps/appmanifest_<id>.acf` describes one installed game.
class SteamSource implements LibrarySource {
  SteamSource(this.host);
  final HostAccess host;

  static const sourceId = 'steam';

  @override
  String get id => sourceId;
  @override
  String get displayName => 'Steam';
  @override
  bool get isSupported => !host.platformKey.contains('android');

  /// Tools and runtimes Steam installs as "apps"; not games.
  static bool isNotAGame(String appId, String name) =>
      appId == '228980' || // Steamworks Common Redistributables
      name.startsWith('Proton') ||
      name.startsWith('Steam Linux Runtime') ||
      name.startsWith('Steamworks Common');

  /// Install states with the "fully installed" bit (4) set.
  static bool isFullyInstalled(String? stateFlags) {
    final flags = int.tryParse(stateFlags ?? '');
    return flags != null && flags & 4 != 0;
  }

  @override
  Future<List<SourceEntry>> scan() async {
    final entries = <String, SourceEntry>{};
    for (final lib in await libraryFolders()) {
      final steamapps = host.path.join(lib, 'steamapps');
      for (final file in await host.listFiles(steamapps)) {
        final name = host.path.basename(file);
        if (!name.startsWith('appmanifest_') || !name.endsWith('.acf')) {
          continue;
        }
        final entry = await _readManifest(file);
        if (entry != null) entries[entry.externalId] = entry;
      }
    }
    return entries.values.toList();
  }

  /// Steam install roots plus every library folder they declare.
  Future<List<String>> libraryFolders() async {
    final libs = <String>[];
    for (final root in await _roots()) {
      if (!libs.contains(root)) libs.add(root);
      final text = await host.readText(
        host.path.join(root, 'steamapps', 'libraryfolders.vdf'),
      );
      if (text == null) continue;
      try {
        final folders = vdfMap(parseVdf(text), 'libraryfolders');
        if (folders == null) continue;
        for (final value in folders.values) {
          // New format: {"path" "..."}; old format: "1" "D:\\Library".
          final path = value is Map<String, Object>
              ? vdfString(value, 'path')
              : value as String;
          if (path != null && path.isNotEmpty && !libs.contains(path)) {
            libs.add(path);
          }
        }
      } on FormatException {
        // Unreadable file: keep the root we already have.
      }
    }
    return libs;
  }

  Future<List<String>> _roots() async {
    final candidates = <String>[];
    final env = host.env;
    if (host.isWindows) {
      final fromRegistry = await _windowsRegistryRoot();
      if (fromRegistry != null) candidates.add(fromRegistry);
      for (final base in [env['ProgramFiles(x86)'], env['ProgramFiles']]) {
        if (base != null) candidates.add(host.path.join(base, 'Steam'));
      }
    } else if (host.isMac) {
      candidates.add('${host.home}/Library/Application Support/Steam');
    } else {
      candidates.addAll([
        '${host.home}/.steam/steam',
        '${host.home}/.local/share/Steam',
        '${host.home}/.var/app/com.valvesoftware.Steam/.local/share/Steam',
      ]);
    }
    final roots = <String>[];
    for (final c in candidates) {
      if (await host.dirExists(host.path.join(c, 'steamapps'))) roots.add(c);
    }
    return roots;
  }

  Future<String?> _windowsRegistryRoot() async {
    try {
      final r = await host.run('reg', [
        'query',
        r'HKCU\Software\Valve\Steam',
        '/v',
        'SteamPath',
      ]);
      if (r.exitCode != 0) return null;
      final m = RegExp(r'SteamPath\s+REG_SZ\s+(.+)')
          .firstMatch(r.stdout.toString());
      // The registry stores forward slashes.
      return m?[1]?.trim().replaceAll('/', r'\');
    } catch (_) {
      return null;
    }
  }

  Future<SourceEntry?> _readManifest(String file) async {
    final text = await host.readText(file);
    if (text == null) return null;
    try {
      final app = vdfMap(parseVdf(text), 'AppState');
      if (app == null) return null;
      final appId = vdfString(app, 'appid');
      final name = vdfString(app, 'name');
      if (appId == null || name == null || name.isEmpty) return null;
      if (!isFullyInstalled(vdfString(app, 'StateFlags'))) return null;
      if (isNotAGame(appId, name)) return null;
      return SourceEntry(
        sourceId: sourceId,
        externalId: appId,
        title: name,
        systemId: sourceId,
        launchTarget: 'steam://rungameid/$appId',
        coverUrl: Uri.parse(
          'https://cdn.cloudflare.steamstatic.com/steam/apps/$appId/library_600x900.jpg',
        ),
      );
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> launch(SourceEntry entry) => host.open(entry.launchTarget);
}
