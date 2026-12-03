import 'dart:io';

import 'package:path/path.dart' as p;

/// Everything the store sources need from the machine: environment, files,
/// processes. Injectable so detection logic is testable on any host.
class HostAccess {
  HostAccess({
    String? platformKey,
    Map<String, String>? environment,
    Future<String?> Function(String path)? readText,
    Future<List<String>> Function(String dir)? listFiles,
    Future<bool> Function(String dir)? dirExists,
    bool Function(String path)? fileExists,
    Future<ProcessResult> Function(String exe, List<String> args)? run,
    Future<void> Function(String exe, List<String> args, String? cwd)? start,
  }) : platformKey = platformKey ?? _hostPlatformKey(),
       env = environment ?? Platform.environment,
       _readText = readText ?? _defaultReadText,
       _listFiles = listFiles ?? _defaultListFiles,
       _dirExists = dirExists ?? ((d) => Directory(d).exists()),
       _fileExists = fileExists ?? ((f) => File(f).existsSync()),
       _run = run ?? Process.run,
       _start = start ?? _defaultStart;

  final String platformKey;
  final Map<String, String> env;
  final Future<String?> Function(String path) _readText;
  final Future<List<String>> Function(String dir) _listFiles;
  final Future<bool> Function(String dir) _dirExists;
  final bool Function(String path) _fileExists;
  final Future<ProcessResult> Function(String exe, List<String> args) _run;
  final Future<void> Function(String exe, List<String> args, String? cwd)
  _start;

  bool get isWindows => platformKey == 'windows';
  bool get isMac => platformKey == 'macos';
  bool get isLinux => platformKey == 'linux';
  p.Context get path => isWindows ? p.windows : p.posix;

  String get home => env['HOME'] ?? env['USERPROFILE'] ?? '';

  static String _hostPlatformKey() {
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isAndroid) return 'android';
    return 'linux';
  }

  /// File contents, or null if missing or unreadable.
  Future<String?> readText(String filePath) => _readText(filePath);

  /// Full paths of the files directly inside [dir]; empty if it is missing.
  Future<List<String>> listFiles(String dir) => _listFiles(dir);

  Future<bool> dirExists(String dir) => _dirExists(dir);

  bool fileExists(String file) => _fileExists(file);

  Future<ProcessResult> run(String exe, List<String> args) => _run(exe, args);

  /// Opens a `scheme://` URI with the OS (which routes it to the launcher
  /// that registered the scheme), or starts an executable detached in its
  /// own folder.
  Future<void> open(String target) {
    if (target.contains('://')) {
      if (isWindows) return _start('cmd', ['/c', 'start', '', target], null);
      return _start(isMac ? 'open' : 'xdg-open', [target], null);
    }
    return _start(target, const [], path.dirname(target));
  }

  static Future<String?> _defaultReadText(String filePath) async {
    try {
      return await File(filePath).readAsString();
    } on FileSystemException {
      return null;
    }
  }

  static Future<List<String>> _defaultListFiles(String dir) async {
    try {
      return [
        await for (final e in Directory(dir).list(followLinks: false))
          if (e is File) e.path,
      ];
    } on FileSystemException {
      return const [];
    }
  }

  static Future<void> _defaultStart(
    String exe,
    List<String> args,
    String? cwd,
  ) async {
    await Process.start(
      exe,
      args,
      workingDirectory: cwd,
      mode: ProcessStartMode.detached,
    );
  }
}
