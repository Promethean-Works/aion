import 'dart:convert';

import '../host_access.dart';
import '../library_source.dart';

/// Installed Epic Games Store games, from the launcher's manifests:
/// one `*.item` JSON file per install. Windows and macOS only; on Linux Epic
/// has no official launcher.
class EpicSource implements LibrarySource {
  EpicSource(this.host);
  final HostAccess host;

  static const sourceId = 'epic';

  @override
  String get id => sourceId;
  @override
  String get displayName => 'Epic Games';
  @override
  bool get isSupported => host.isWindows || host.isMac;

  String? get _manifestDir {
    if (host.isWindows) {
      final data = host.env['ProgramData'] ?? r'C:\ProgramData';
      return host.path.join(
        data,
        'Epic',
        'EpicGamesLauncher',
        'Data',
        'Manifests',
      );
    }
    if (host.isMac) {
      return '${host.home}/Library/Application Support/Epic/'
          'EpicGamesLauncher/Data/Manifests';
    }
    return null;
  }

  @override
  Future<List<SourceEntry>> scan() async {
    final dir = _manifestDir;
    if (dir == null) return const [];
    final entries = <String, SourceEntry>{};
    for (final file in await host.listFiles(dir)) {
      if (!file.toLowerCase().endsWith('.item')) continue;
      final text = await host.readText(file);
      if (text == null) continue;
      final entry = parseManifest(text);
      if (entry != null) entries[entry.externalId] = entry;
    }
    return entries.values.toList();
  }

  /// One manifest -> an entry, or null for DLC, tools and half-finished
  /// installs.
  static SourceEntry? parseManifest(String json) {
    final Object? data;
    try {
      data = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (data is! Map<String, dynamic>) return null;
    final appName = data['AppName'];
    final title = data['DisplayName'];
    if (appName is! String || appName.isEmpty) return null;
    if (title is! String || title.isEmpty) return null;
    if (data['bIsIncompleteInstall'] == true) return null;
    final categories = data['AppCategories'];
    if (categories is List &&
        !categories.map((c) => c.toString().toLowerCase()).contains('games')) {
      return null;
    }
    return SourceEntry(
      sourceId: sourceId,
      externalId: appName,
      title: title,
      systemId: sourceId,
      launchTarget:
          'com.epicgames.launcher://apps/${Uri.encodeComponent(appName)}'
          '?action=launch&silent=true',
    );
  }

  @override
  Future<void> launch(SourceEntry entry) => host.open(entry.launchTarget);
}
