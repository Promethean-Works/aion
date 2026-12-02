import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:installed_apps/installed_apps.dart';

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
    if (_archives.needsExtraction(path, systemExtensions)) {
      path = await _archives.extract(path, systemExtensions);
    }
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
      flags: const [Flag.FLAG_ACTIVITY_NEW_TASK],
    );
    await intent.launch();
    await database.recordGameLaunch(game.id, game.playCount);
  }
}
