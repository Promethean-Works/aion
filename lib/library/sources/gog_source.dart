import '../host_access.dart';
import '../library_source.dart';

/// Installed GOG games on Windows, from the registry keys GOG's installers
/// write under `HKLM\SOFTWARE\WOW6432Node\GOG.com\Games`. Launched through
/// their own executable, so GOG Galaxy is not required.
class GogSource implements LibrarySource {
  GogSource(this.host);
  final HostAccess host;

  static const sourceId = 'gog';
  static const registryKey = r'HKLM\SOFTWARE\WOW6432Node\GOG.com\Games';

  @override
  String get id => sourceId;
  @override
  String get displayName => 'GOG';
  @override
  bool get isSupported => host.isWindows;

  @override
  Future<List<SourceEntry>> scan() async {
    final ProcessResultLike result;
    try {
      final r = await host.run('reg', ['query', registryKey, '/s']);
      result = (exitCode: r.exitCode, stdout: r.stdout.toString());
    } catch (_) {
      return const []; // `reg` unavailable
    }
    if (result.exitCode != 0) return const []; // GOG not installed
    return parseRegistryDump(result.stdout);
  }

  /// Parses `reg query <key> /s` output: a header line per game key followed
  /// by indented `name  REG_SZ  value` lines.
  static List<SourceEntry> parseRegistryDump(String dump) {
    final entries = <String, SourceEntry>{};
    var values = <String, String>{};

    void flush() {
      final id = values['gameID'];
      final name = values['gameName'];
      final exe = values['exe'];
      if (id != null && name != null && exe != null && exe.isNotEmpty) {
        entries[id] = SourceEntry(
          sourceId: sourceId,
          externalId: id,
          title: name,
          systemId: sourceId,
          launchTarget: exe,
        );
      }
      values = {};
    }

    final valueLine = RegExp(r'^\s+(\S+)\s+REG_\w+\s*(.*)$');
    for (final line in dump.split(RegExp(r'\r?\n'))) {
      if (line.startsWith('HKEY_')) {
        flush();
      } else {
        final m = valueLine.firstMatch(line);
        if (m != null) values[m[1]!] = m[2]!.trim();
      }
    }
    flush();
    return entries.values.toList();
  }

  @override
  Future<void> launch(SourceEntry entry) => host.open(entry.launchTarget);
}

typedef ProcessResultLike = ({int exitCode, String stdout});
