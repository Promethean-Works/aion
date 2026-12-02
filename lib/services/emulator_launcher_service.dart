import 'package:android_intent_plus/android_intent.dart';

import 'dart:io';

import 'package:android_intent_plus/flag.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import '../models/config_models.dart';
import 'archive_extraction_service.dart';

class AndroidEmulatorLauncherService {
  final _archives = ArchiveExtractionService();

  Future<Map<String, bool>> checkAllEmulatorsInstalled(
    List<EmulatorProfile> emulators,
  ) async {
    final result = <String, bool>{};
    for (final e in emulators) {
      try {
        result[e.id] =
            await InstalledApps.isAppInstalled(e.packageName) ?? false;
      } catch (_) {
        result[e.id] = false;
      }
    }
    return result;
  }

  /// Opens the emulator's download page: its explicit `downloadUrl` if set,
  /// otherwise the Play Store listing (falling back to the Play web page when
  /// no Play Store is present).
  Future<void> openInstallPage(EmulatorProfile emulator) async {
    Future<void> view(String url) => AndroidIntent(
      action: 'android.intent.action.VIEW',
      data: url,
      flags: const [Flag.FLAG_ACTIVITY_NEW_TASK],
    ).launch();
    final direct = emulator.downloadUrl;
    if (direct != null) return view(direct);
    try {
      await view('market://details?id=${emulator.packageName}');
    } catch (_) {
      await view(
        'https://play.google.com/store/apps/details?id=${emulator.packageName}',
      );
    }
  }

  bool _isRetroArch(EmulatorProfile e) =>
      e.packageName.startsWith('com.retroarch');

  /// Largest ROM copied into RetroArch's folder; bigger files (disc images)
  /// are passed by their original path instead of being duplicated.
  static const _maxStagedBytes = 256 * 1024 * 1024;

  /// RetroArch from Google Play uses scoped storage and requests no storage
  /// permission, so it cannot open ROMs outside its own folders (it shows a
  /// black screen). Aion has "All files access", so it copies the ROM into
  /// `Android/media/<retroarch package>/aion_roms`, which RetroArch can read.
  /// Only the game being launched is kept there.
  Future<String> _stageForRetroArch(
    EmulatorProfile emulator,
    String path,
  ) async {
    final external =
        await getExternalStorageDirectory(); // …/Android/data/<aion>/files
    if (external == null) return path;
    final parts = p.split(external.path);
    final i = parts.indexOf('data');
    if (i < 1 || parts[i - 1] != 'Android') return path;
    final stageDir = Directory(
      p.joinAll([
        ...parts.sublist(0, i),
        'media',
        emulator.packageName,
        'aion_roms',
      ]),
    );
    if (path.startsWith(stageDir.path)) return path;
    final source = File(path);
    if (!await source.exists()) return path;
    final size = await source.length();
    if (size > _maxStagedBytes) return path;

    final target = File(p.join(stageDir.path, p.basename(path)));
    if (await stageDir.exists()) {
      await for (final e in stageDir.list()) {
        if (e.path != target.path) await e.delete(recursive: true);
      }
    } else {
      await stageDir.create(recursive: true);
    }
    if (!await target.exists() || await target.length() != size) {
      await source.copy(target.path);
    }
    return target.path;
  }

  /// Direct download of the RetroArch build from retroarch.com. Unlike the
  /// Google Play build it can read ROM paths directly (no copy needed). It has
  /// a different signature, so the Play build must be uninstalled first.
  static const retroArchDirectDownloadUrl =
      'https://buildbot.libretro.com/stable/1.22.2/android/RetroArch_aarch64.apk';

  Future<void> openRetroArchDirectDownload() => AndroidIntent(
    action: 'android.intent.action.VIEW',
    data: retroArchDirectDownloadUrl,
    flags: const [Flag.FLAG_ACTIVITY_NEW_TASK],
  ).launch();

  /// Picks emulator: per-game override, else the system's default.
  EmulatorProfile? resolveEmulator({
    required Game game,
    required List<SystemConfig> systems,
    required List<EmulatorProfile> emulators,
  }) {
    String? id = game.emulatorOverrideId;
    if (id == null) {
      for (final s in systems) {
        if (s.id == game.systemId) id = s.defaultEmulatorId;
      }
    }
    for (final e in emulators) {
      if (e.id == id) return e;
    }
    return null;
  }

  Future<void> launchGame({
    required Game game,
    required EmulatorProfile emulator,
    required AppDatabase database,
    List<String> systemExtensions = const [],
  }) async {
    var path = game.filePath;
    final passZipThrough =
        emulator.readsZip && path.toLowerCase().endsWith('.zip');
    if (!passZipThrough && _archives.needsExtraction(path, systemExtensions)) {
      path = await _archives.extract(path, systemExtensions);
    }
    if (_isRetroArch(emulator)) path = await _stageForRetroArch(emulator, path);
    final extras = <String, dynamic>{
      for (final entry in emulator.extras.entries)
        entry.key: entry.value is String
            ? (entry.value as String).replaceAll('{file.path}', path)
            : entry.value,
    };
    final data = emulator.useDataUri
        ? (path.startsWith('content://') ? path : Uri.file(path).toString())
        : null;

    final intent = AndroidIntent(
      action: emulator.intentAction,
      package: emulator.packageName,
      componentName: emulator.activity,
      data: data,
      arguments: extras.isEmpty ? null : extras,
      flags: [
        Flag.FLAG_ACTIVITY_NEW_TASK,
        // RetroArch shows a black screen if an old RetroActivity instance is
        // reused; the documented launch uses a fresh task (`am start` with
        // --activity-clear-task --activity-clear-top).
        if (emulator.packageName.startsWith('com.retroarch')) ...[
          Flag.FLAG_ACTIVITY_CLEAR_TOP,
          Flag.FLAG_ACTIVITY_CLEAR_TASK,
        ],
      ],
    );
    await intent.launch();
    await database.recordGameLaunch(game.id, game.playCount);
  }
}
