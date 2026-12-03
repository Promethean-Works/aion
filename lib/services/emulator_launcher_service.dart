import 'package:android_intent_plus/android_intent.dart';

import 'dart:io';

import 'package:android_intent_plus/flag.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import '../models/config_models.dart';
import '../platform/emulator_launcher.dart';
import '../platform/launch_spec.dart';
import 'archive_extraction_service.dart';

class AndroidEmulatorLauncherService implements EmulatorLauncher {
  final _archives = ArchiveExtractionService();

  @override
  String get platformKey => 'android';

  @override
  Future<Map<String, bool>> checkInstalled(
    List<EmulatorProfile> emulators,
  ) async {
    final result = <String, bool>{};
    for (final e in emulators) {
      final spec = e.android;
      if (spec == null) {
        result[e.id] = false;
        continue;
      }
      try {
        result[e.id] =
            await InstalledApps.isAppInstalled(spec.packageName) ?? false;
      } catch (_) {
        result[e.id] = false;
      }
    }
    return result;
  }

  /// Opens the emulator's download page: its explicit `downloadUrl` if set,
  /// otherwise the Play Store listing (falling back to the Play web page when
  /// no Play Store is present).
  @override
  Future<void> openInstallPage(EmulatorProfile emulator) async {
    Future<void> view(String url) => AndroidIntent(
      action: 'android.intent.action.VIEW',
      data: url,
      flags: const [Flag.FLAG_ACTIVITY_NEW_TASK],
    ).launch();
    final spec = emulator.android;
    if (spec == null) return;
    final direct = spec.downloadUrl;
    if (direct != null) return view(direct);
    try {
      await view('market://details?id=${spec.packageName}');
    } catch (_) {
      await view(
        'https://play.google.com/store/apps/details?id=${spec.packageName}',
      );
    }
  }

  bool _isRetroArch(AndroidLaunchSpec spec) =>
      spec.packageName.startsWith('com.retroarch');

  /// Largest ROM copied into RetroArch's folder; bigger files (disc images)
  /// are passed by their original path instead of being duplicated.
  static const _maxStagedBytes = 256 * 1024 * 1024;

  /// RetroArch from Google Play uses scoped storage and requests no storage
  /// permission, so it cannot open ROMs outside its own folders (it shows a
  /// black screen). Aion has "All files access", so it copies the ROM into
  /// `Android/media/<retroarch package>/aion_roms`, which RetroArch can read.
  /// Only the game being launched is kept there.
  Future<String> _stageForRetroArch(AndroidLaunchSpec spec, String path) async {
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
        spec.packageName,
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
  }) => resolveEmulatorFor(
    systemId: game.systemId,
    overrideId: game.emulatorOverrideId,
    systems: systems,
    emulators: emulators,
  );

  Future<void> launchGame({
    required Game game,
    required EmulatorProfile emulator,
    required AppDatabase database,
    List<String> systemExtensions = const [],
  }) async {
    await launch(
      LaunchRequest(
        filePath: game.filePath,
        emulator: emulator,
        systemExtensions: systemExtensions,
      ),
    );
    await database.recordGameLaunch(game.id, game.playCount);
  }

  @override
  Future<void> launch(LaunchRequest request) async {
    final emulator = request.emulator;
    final spec = emulator.android;
    if (spec == null) {
      throw StateError('${emulator.displayName} has no Android launch spec');
    }
    final systemExtensions = request.systemExtensions;
    var path = request.filePath;
    final passZipThrough =
        emulator.readsZip && path.toLowerCase().endsWith('.zip');
    if (!passZipThrough && _archives.needsExtraction(path, systemExtensions)) {
      path = await _archives.extract(path, systemExtensions);
    }
    if (_isRetroArch(spec)) path = await _stageForRetroArch(spec, path);
    final extras = <String, dynamic>{
      for (final entry in spec.extras.entries)
        entry.key: entry.value is String
            ? (entry.value as String).replaceAll('{file.path}', path)
            : entry.value,
    };
    final data = spec.useDataUri
        ? (path.startsWith('content://') ? path : Uri.file(path).toString())
        : null;

    final intent = AndroidIntent(
      action: spec.intentAction,
      package: spec.packageName,
      componentName: spec.activity,
      data: data,
      arguments: extras.isEmpty ? null : extras,
      flags: [
        Flag.FLAG_ACTIVITY_NEW_TASK,
        // RetroArch shows a black screen if an old RetroActivity instance is
        // reused; the documented launch uses a fresh task (`am start` with
        // --activity-clear-task --activity-clear-top).
        if (_isRetroArch(spec)) ...[
          Flag.FLAG_ACTIVITY_CLEAR_TOP,
          Flag.FLAG_ACTIVITY_CLEAR_TASK,
        ],
      ],
    );
    await intent.launch();
  }
}
