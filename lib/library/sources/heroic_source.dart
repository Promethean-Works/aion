import 'dart:convert';

import '../host_access.dart';
import '../library_source.dart';

/// Games installed through Heroic Games Launcher (Epic, GOG, Amazon and
/// sideloaded apps), read from Heroic's own JSON files. Heroic is mostly used on Linux,
/// where there are no official Epic or GOG launchers.
///
/// Files, relative to Heroic's config folder:
/// - `legendaryConfig/legendary/installed.json`: Epic, an object keyed by app name
/// - `gog_store/installed.json`: GOG, `{"installed": [...]}`
/// - `nile_config/nile/installed.json`: Amazon, an array of `{id, version, path}`;
///   titles come from `nile_config/nile/library.json`, an array of
///   `{id, product: {id, title}}`
/// - `sideload_apps/library.json`: added by hand, `{"games": [...]}`
///
/// A game that you also own through the Epic or GOG launcher itself shows up
/// under both sources.
class HeroicSource implements LibrarySource {
  HeroicSource(this.host);
  final HostAccess host;

  static const sourceId = 'heroic';

  @override
  String get id => sourceId;
  @override
  String get displayName => 'Heroic';
  @override
  bool get isSupported => host.isWindows || host.isMac || host.isLinux;

  /// Heroic's config folders, most likely first.
  List<String> get configFolders {
    final env = host.env;
    if (host.isWindows) {
      final appData =
          env['APPDATA'] ?? host.path.join(host.home, 'AppData', 'Roaming');
      return [host.path.join(appData, 'heroic')];
    }
    if (host.isMac) {
      return ['${host.home}/Library/Application Support/heroic'];
    }
    final config = env['XDG_CONFIG_HOME'] ?? '${host.home}/.config';
    return [
      '$config/heroic',
      '${host.home}/.var/app/com.heroicgameslauncher.hgl/config/heroic',
    ];
  }

  @override
  Future<List<SourceEntry>> scan() async {
    final entries = <String, SourceEntry>{};
    for (final folder in configFolders) {
      if (!await host.dirExists(folder)) continue;
      final join = host.path.join;
      for (final e in [
        ...parseLegendary(
          await host.readText(
            join(folder, 'legendaryConfig', 'legendary', 'installed.json'),
          ),
        ),
        ...parseGog(
          await host.readText(join(folder, 'gog_store', 'installed.json')),
        ),
        ...parseNile(
          await host.readText(
            join(folder, 'nile_config', 'nile', 'installed.json'),
          ),
          await host.readText(
            join(folder, 'nile_config', 'nile', 'library.json'),
          ),
        ),
        ...parseSideload(
          await host.readText(join(folder, 'sideload_apps', 'library.json')),
        ),
      ]) {
        entries.putIfAbsent(e.externalId, () => e);
      }
    }
    return entries.values.toList();
  }

  static Object? _decode(String? text) {
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  static SourceEntry _entry(
    String runner,
    String appName,
    String title, {
    Uri? cover,
  }) => SourceEntry(
    sourceId: sourceId,
    externalId: '$runner:$appName',
    title: title,
    systemId: sourceId,
    launchTarget:
        'heroic://launch?appName=${Uri.encodeQueryComponent(appName)}&runner=$runner',
    coverUrl: cover,
  );

  /// Epic via legendary: `{ "<app_name>": { "title", "install_path", ... } }`.
  static List<SourceEntry> parseLegendary(String? text) {
    final data = _decode(text);
    if (data is! Map<String, dynamic>) return const [];
    return [
      for (final e in data.entries)
        if (e.value is Map<String, dynamic> &&
            (e.value as Map<String, dynamic>)['is_dlc'] != true)
          _entry(
            'legendary',
            e.key,
            _text((e.value as Map<String, dynamic>)['title']) ?? e.key,
          ),
    ];
  }

  /// GOG: `{ "installed": [ { "appName", "install_path", ... } ] }`. The
  /// installed list has no title, so the install folder's name stands in.
  static List<SourceEntry> parseGog(String? text) {
    final data = _decode(text);
    final list = data is Map<String, dynamic> ? data['installed'] : null;
    if (list is! List) return const [];
    final out = <SourceEntry>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      final appName = _text(item['appName']);
      if (appName == null || appName == 'gog-redist') continue;
      if (item['is_dlc'] == true) continue;
      out.add(
        _entry('gog', appName, _folderName(item['install_path']) ?? appName),
      );
    }
    return out;
  }

  /// Amazon via Nile. `installed.json` is an array of `{id, version, path}`,
  /// where `id` is the product id; `library.json` is an array of
  /// `{id, product: {id, title}}` and supplies the titles (a title can be
  /// missing, then the install folder's name is used).
  static List<SourceEntry> parseNile(String? installed, String? library) {
    final list = _decode(installed);
    if (list is! List) return const [];

    final titles = <String, String>{};
    final lib = _decode(library);
    if (lib is List) {
      for (final item in lib) {
        if (item is! Map<String, dynamic>) continue;
        final product = item['product'];
        final productMap = product is Map<String, dynamic> ? product : null;
        final id = _text(productMap?['id']) ?? _text(item['id']);
        final title = _text(productMap?['title']);
        if (id != null && title != null) titles[id] = title;
      }
    }

    final out = <SourceEntry>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      final id = _text(item['id']);
      if (id == null) continue;
      out.add(
        _entry('nile', id, titles[id] ?? _folderName(item['path']) ?? id),
      );
    }
    return out;
  }

  /// Last segment of an install path, for either kind of separator.
  static String? _folderName(Object? path) {
    final text = _text(path);
    if (text == null) return null;
    return text.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).lastOrNull;
  }

  /// Sideloaded apps: `{ "games": [ { "app_name", "title", "is_installed" } ] }`.
  static List<SourceEntry> parseSideload(String? text) {
    final data = _decode(text);
    final list = data is Map<String, dynamic> ? data['games'] : null;
    if (list is! List) return const [];
    final out = <SourceEntry>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      final appName = _text(item['app_name']);
      if (appName == null || item['is_installed'] == false) continue;
      final art = _text(item['art_cover']);
      Uri? cover;
      if (art != null && art.startsWith('http')) cover = Uri.tryParse(art);
      out.add(
        _entry(
          'sideload',
          appName,
          _text(item['title']) ?? appName,
          cover: cover,
        ),
      );
    }
    return out;
  }

  static String? _text(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  @override
  Future<void> launch(SourceEntry entry) => host.open(entry.launchTarget);
}
