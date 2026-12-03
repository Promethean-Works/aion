import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/config_models.dart';
import '../services/archive_extraction_service.dart';
import 'emulator_launcher.dart';
import 'launch_spec.dart';

/// A runnable command: [executable] plus arguments that go before the game's
/// own [DesktopLaunchSpec.args] (e.g. `flatpak run <id>`).
class ResolvedCommand {
  final String executable;
  final List<String> prefixArgs;

  /// Folder to run in. Portable emulators (RPCS3, PCSX2 portable) look for
  /// their data next to the executable.
  final String? workingDirectory;

  const ResolvedCommand(
    this.executable, {
    this.prefixArgs = const [],
    this.workingDirectory,
  });

  @override
  String toString() => [executable, ...prefixArgs].join(' ');
}

/// [EmulatorLauncher] for Windows, Linux and macOS: finds the emulator and
/// spawns it as a detached process.
///
/// Lookup order for a profile: the user's chosen executable
/// ([userExecutable]), Flatpak (Linux), the macOS app bundle, the spec's
/// `searchPaths`, `PATH`, then a scan of emulator folders (user-added ones
/// first, then common Batocera/RetroBat/EmuDeck-style locations).
///
/// Every platform dependency is injectable so the lookup and argument logic
/// can be tested on any host.
class DesktopEmulatorLauncher implements EmulatorLauncher {
  DesktopEmulatorLauncher({
    String? platformKey,
    Map<String, String>? environment,
    bool Function(String path)? fileExists,
    bool Function(String path)? bundleExists,
    Future<ProcessResult> Function(String exe, List<String> args)? run,
    Future<void> Function(
      String exe,
      List<String> args, {
      String? workingDirectory,
    })?
    start,
    this.userExecutable,
    this.userSearchRoots,
    List<String> Function(String dir)? listSubdirs,
    ArchiveExtractionService? archives,
  }) : platformKey = platformKey ?? _hostPlatformKey(),
       _env = environment ?? Platform.environment,
       _fileExists = fileExists ?? ((path) => File(path).existsSync()),
       // A macOS `.app` is a directory, so it needs its own check. When only
       // `fileExists` is injected (tests) it answers for both.
       _bundleExists =
           bundleExists ??
           fileExists ??
           ((path) => Directory(path).existsSync()),
       _run = run ?? Process.run,
       _start = start ?? _spawnDetached,
       _listSubdirs = listSubdirs ?? _listSubdirsOnDisk,
       _archives = archives ?? ArchiveExtractionService();

  @override
  final String platformKey;

  /// The executable the user picked for an emulator id (Settings), if any.
  final Future<String?> Function(String emulatorId)? userExecutable;

  /// Folders the user added (Settings) to scan for emulators, for example a
  /// Batocera/RetroBat/EmuDeck `emulators` share or a portable-apps folder.
  final Future<List<String>> Function()? userSearchRoots;

  final List<String> Function(String dir) _listSubdirs;
  final Map<String, String> _env;
  final bool Function(String path) _fileExists;
  final bool Function(String path) _bundleExists;
  final Future<ProcessResult> Function(String exe, List<String> args) _run;
  final Future<void> Function(
    String exe,
    List<String> args, {
    String? workingDirectory,
  })
  _start;
  final ArchiveExtractionService _archives;

  bool get _isWindows => platformKey == 'windows';
  bool get _isMac => platformKey == 'macos';
  bool get _isLinux => platformKey == 'linux';
  p.Context get _path => _isWindows ? p.windows : p.posix;

  static String _hostPlatformKey() {
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    return 'linux';
  }

  static List<String> _listSubdirsOnDisk(String dir) {
    try {
      return [
        for (final e in Directory(dir).listSync(followLinks: false))
          if (e is Directory) e.path,
      ];
    } on FileSystemException {
      return const [];
    }
  }

  /// Folders where frontends and emulator bundles (Batocera, RetroBat,
  /// EmuDeck, hand-made `Emulators` folders) keep their emulators.
  List<String> get defaultSearchRoots => switch (platformKey) {
    'windows' => [
      for (final drive in const ['C:', 'D:', 'E:', 'F:']) ...[
        '$drive\\Emulators',
        '$drive\\Emulation',
        '$drive\\RetroBat\\emulators',
        '$drive\\Batocera\\emulators',
        '$drive\\Games\\Emulators',
      ],
      '%USERPROFILE%\\Emulators',
      '%USERPROFILE%\\Games\\Emulators',
      '%USERPROFILE%\\Desktop\\Emulators',
      '%USERPROFILE%\\scoop\\apps',
      '%LOCALAPPDATA%\\Programs',
    ],
    'macos' => [
      '~/Emulators',
      '~/Emulation',
      '~/Games/Emulators',
      '/Applications/Emulators',
    ],
    _ => [
      '~/Emulators',
      '~/Emulation/tools',
      '~/Emulation',
      '~/Games/Emulators',
      '~/Applications',
      '~/.local/bin',
      '~/bin',
      '/userdata/system', // Batocera
      '/opt',
    ],
  };

  static const _maxScanDepth = 3;
  static const _maxScanDirs = 1500;

  /// Breadth-first search of [roots] (and their subfolders, a few levels
  /// deep) for [spec]'s executable. Shallow folders win over deep ones.
  String? _scanRoots(Iterable<String> roots, DesktopLaunchSpec spec) {
    var queue = [for (final r in roots) _expand(r)];
    final seen = <String>{};
    for (var depth = 0; depth <= _maxScanDepth; depth++) {
      final next = <String>[];
      for (final dir in queue) {
        if (!seen.add(dir) || seen.length > _maxScanDirs) continue;
        final found = _firstExisting(dir, spec.executable);
        if (found != null) return found;
        if (depth < _maxScanDepth) next.addAll(_listSubdirs(dir));
      }
      queue = next;
    }
    return null;
  }

  static Future<void> _spawnDetached(
    String exe,
    List<String> args, {
    String? workingDirectory,
  }) async {
    await Process.start(
      exe,
      args,
      workingDirectory: workingDirectory,
      mode: ProcessStartMode.detached,
    );
  }

  DesktopLaunchSpec? _specOf(EmulatorProfile e) {
    final spec = e.specFor(platformKey);
    return spec is DesktopLaunchSpec ? spec : null;
  }

  @override
  Future<Map<String, bool>> checkInstalled(
    List<EmulatorProfile> emulators,
  ) async => {for (final e in emulators) e.id: await resolveCommand(e) != null};

  /// Finds how to start [emulator] here, or null if it isn't installed or has
  /// no desktop spec for this platform.
  Future<ResolvedCommand?> resolveCommand(EmulatorProfile emulator) async {
    final spec = _specOf(emulator);
    if (spec == null) return null;

    final chosen = await userExecutable?.call(emulator.id);
    if (chosen != null && chosen.isNotEmpty) {
      final command = _chosenCommand(chosen, spec);
      if (command != null) return command;
    }

    if (_isLinux && spec.flatpak != null && await _flatpakInstalled(spec)) {
      return ResolvedCommand('flatpak', prefixArgs: ['run', spec.flatpak!]);
    }

    final app = spec.macApp;
    if (_isMac && app != null) {
      for (final dir in ['/Applications', _expand('~/Applications')]) {
        final bundle = '$dir/$app.app';
        if (_bundleExists(bundle)) {
          return ResolvedCommand('open', prefixArgs: ['-a', bundle, '--args']);
        }
      }
    }

    for (final dir in spec.searchPaths) {
      final found = _firstExisting(_expand(dir), spec.executable);
      if (found != null) return _directCommand(found);
    }

    final sep = _isWindows ? ';' : ':';
    for (final dir in (_env['PATH'] ?? _env['Path'] ?? '').split(sep)) {
      if (dir.isEmpty) continue;
      final found = _firstExisting(dir, spec.executable);
      if (found != null) return _directCommand(found);
    }

    // Last resort: emulator folders, the user's first.
    final found = _scanRoots([
      ...?await userSearchRoots?.call(),
      ...defaultSearchRoots,
    ], spec);
    if (found != null) return _directCommand(found);
    return null;
  }

  /// A path the user picked: an executable, or on macOS an `.app` bundle,
  /// which runs through the binary inside it (so arguments reach an already
  /// running app) or, failing that, `open -a`.
  ResolvedCommand? _chosenCommand(String chosen, DesktopLaunchSpec spec) {
    if (_isMac && chosen.endsWith('.app') && _bundleExists(chosen)) {
      final inner = _path.join(chosen, 'Contents', 'MacOS', spec.executable);
      return _fileExists(inner)
          ? _directCommand(inner)
          : ResolvedCommand('open', prefixArgs: ['-a', chosen, '--args']);
    }
    return _fileExists(chosen) ? _directCommand(chosen) : null;
  }

  ResolvedCommand _directCommand(String exe) =>
      ResolvedCommand(exe, workingDirectory: _path.dirname(exe));

  Future<bool> _flatpakInstalled(DesktopLaunchSpec spec) async {
    try {
      final r = await _run('flatpak', ['info', spec.flatpak!]);
      return r.exitCode == 0;
    } on ProcessException {
      return false; // flatpak itself is not installed
    }
  }

  String? _firstExisting(String dir, String executable) {
    final names = [
      executable,
      // Windows resolves bare names through PATHEXT; mimic the common ones.
      if (_isWindows && _path.extension(executable).isEmpty)
        for (final ext in const ['.exe', '.cmd', '.bat']) '$executable$ext',
    ];
    for (final name in names) {
      final candidate = _path.join(dir, name);
      if (_fileExists(candidate)) return candidate;
    }
    return null;
  }

  /// Expands a leading `~` and `%VAR%` references.
  String _expand(String value) {
    final home = _env['HOME'] ?? _env['USERPROFILE'] ?? '';
    var out = value == '~' || value.startsWith('~/') || value.startsWith(r'~\')
        ? '$home${value.substring(1)}'
        : value;
    out = out.replaceAllMapped(RegExp(r'%([^%]+)%'), (m) {
      final name = m[1]!;
      return _env[name] ?? _env[name.toUpperCase()] ?? m[0]!;
    });
    return out;
  }

  /// Replaces `{file.path}`, `{file.dir}` and `{home}` (the user's home
  /// folder, for per-user data such as RetroArch's cores) in each argument.
  List<String> buildArgs(DesktopLaunchSpec spec, String filePath) {
    final home = _env['HOME'] ?? _env['USERPROFILE'] ?? '';
    return [
      for (final a in spec.args)
        a
            .replaceAll('{file.path}', filePath)
            .replaceAll('{file.dir}', _path.dirname(filePath))
            .replaceAll('{home}', home),
    ];
  }

  @override
  Future<void> launch(LaunchRequest request) async {
    final emulator = request.emulator;
    final spec = _specOf(emulator);
    if (spec == null) {
      throw StateError(
        '${emulator.displayName} has no $platformKey launch spec',
      );
    }
    final command = await resolveCommand(emulator);
    if (command == null) {
      throw StateError(
        '${emulator.displayName} was not found. Install it or set its '
        'executable in Settings.',
      );
    }

    var path = request.filePath;
    final passZipThrough =
        emulator.readsZip && path.toLowerCase().endsWith('.zip');
    if (!passZipThrough &&
        _archives.needsExtraction(path, request.systemExtensions)) {
      path = await _archives.extract(path, request.systemExtensions);
    }

    await _start(command.executable, [
      ...command.prefixArgs,
      ...buildArgs(spec, path),
    ], workingDirectory: command.workingDirectory);
  }

  /// Opens the emulator's download page in the default browser. Does nothing
  /// when the profile has no `downloadUrl` for this platform.
  @override
  Future<void> openInstallPage(EmulatorProfile emulator) async {
    final url = _specOf(emulator)?.downloadUrl;
    if (url == null) return;
    if (_isWindows) {
      await _run('cmd', ['/c', 'start', '', url]);
    } else {
      await _run(_isMac ? 'open' : 'xdg-open', [url]);
    }
  }
}
