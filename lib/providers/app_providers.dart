import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../database/app_database.dart';
import '../models/config_models.dart';
import '../services/audio_service.dart';
import '../services/config_loader_service.dart';
import '../library/host_access.dart';
import '../library/library_source.dart';
import '../library/library_sync_service.dart';
import '../platform/desktop_emulator_launcher.dart';
import '../platform/emulator_launcher.dart';
import '../services/emulator_launcher_service.dart';
import '../services/metadata_scraper_service.dart';
import '../services/rom_scanner_service.dart';
import '../services/save_sync_service.dart';
import '../services/saf_storage_service.dart';

class ControllerConfig {
  final double analogDeadzone;
  final bool swapAcceptBack; // Nintendo B/A vs Xbox A/B layout

  const ControllerConfig({
    this.analogDeadzone = 0.55,
    this.swapAcceptBack = false,
  });

  ControllerConfig copyWith({double? analogDeadzone, bool? swapAcceptBack}) =>
      ControllerConfig(
        analogDeadzone: analogDeadzone ?? this.analogDeadzone,
        swapAcceptBack: swapAcceptBack ?? this.swapAcceptBack,
      );
}

class AppearanceState {
  final int gridColumns;
  final String themeId;
  final bool showPlatformBadges;
  final Color accentColor;
  final String layoutMode; // grid | carousel | list

  const AppearanceState({
    this.gridColumns = 5,
    this.themeId = 'midnight',
    this.showPlatformBadges = true,
    this.accentColor = const Color(0xFF38BDF8),
    this.layoutMode = 'grid',
  });

  AppearanceState copyWith({
    int? gridColumns,
    String? themeId,
    bool? showPlatformBadges,
    Color? accentColor,
    String? layoutMode,
  }) => AppearanceState(
    gridColumns: gridColumns ?? this.gridColumns,
    themeId: themeId ?? this.themeId,
    showPlatformBadges: showPlatformBadges ?? this.showPlatformBadges,
    accentColor: accentColor ?? this.accentColor,
    layoutMode: layoutMode ?? this.layoutMode,
  );
}

const kFavoritesFilter = '__favorites__';
const kRecentFilter = '__recent__';
const kUnplayedFilter = '__unplayed__';
const kAndroidAppsFilter = '__android_apps__';
const kCollectionPrefix = 'collection:';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Settings key holding the executable the user picked for a desktop
/// emulator, used before any automatic lookup.
String emulatorExecutableSettingKey(String emulatorId) =>
    'emulator_exe_$emulatorId';

/// Settings key holding extra folders to scan for emulators, one per line.
const emulatorSearchRootsSettingKey = 'emulator_search_roots';

List<String> parseSearchRoots(String? raw) => [
  for (final l in (raw ?? '').split('\n'))
    if (l.trim().isNotEmpty) l.trim(),
];

String encodeSearchRoots(List<String> roots) => roots.join('\n');

/// The launcher for this platform: Android intents, or spawned processes on
/// Windows, Linux and macOS.
final launcherServiceProvider = Provider<EmulatorLauncher>((ref) {
  if (Platform.isAndroid) return AndroidEmulatorLauncherService();
  final db = ref.watch(databaseProvider);
  return DesktopEmulatorLauncher(
    userExecutable: (id) => db.getSetting(emulatorExecutableSettingKey(id)),
    userSearchRoots: () async =>
        parseSearchRoots(await db.getSetting(emulatorSearchRootsSettingKey)),
  );
});
final hostAccessProvider = Provider((ref) => HostAccess());
final librarySourcesProvider = Provider<List<LibrarySource>>(
  (ref) => defaultLibrarySources(ref.watch(hostAccessProvider)),
);
final librarySyncServiceProvider = Provider((ref) => LibrarySyncService());
final scannerServiceProvider = Provider((ref) => RomScannerService());
final scraperServiceProvider = Provider((ref) => MetadataScraperService());
final saveSyncServiceProvider = Provider((ref) => SaveSyncService());
final safStorageServiceProvider = Provider((ref) => SafStorageService());

/// Bundled systems.json with per-system folder-name overrides (`folders_<id>` settings).
final systemsConfigProvider = FutureProvider<List<SystemConfig>>((ref) async {
  final base = await ConfigLoaderService.loadSystems();
  final db = ref.watch(databaseProvider);
  final out = <SystemConfig>[];
  for (final s in base) {
    final raw = await db.getSetting('folders_${s.id}');
    final names = raw == null || raw.trim().isEmpty
        ? s.folderNames
        : raw
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
    // A user-chosen system-wide emulator/core replaces the bundled default.
    final chosen = await db.getSetting(systemEmulatorSettingKey(s.id));
    out.add(
      SystemConfig(
        id: s.id,
        name: s.name,
        shortName: s.shortName,
        folderNames: names,
        accentColor: s.accentColor,
        supportedExtensions: s.supportedExtensions,
        defaultEmulatorId: chosen ?? s.defaultEmulatorId,
        screenscraperId: s.screenscraperId,
      ),
    );
  }
  return [...out, ...storeSystems];
});

/// Emulator profiles that can run on this platform. Every picker reads this,
/// so profiles without a launch spec for the current platform never show up.
final emulatorsConfigProvider = FutureProvider<List<EmulatorProfile>>((
  ref,
) async {
  final all = await ConfigLoaderService.loadEmulators();
  return emulatorsForPlatform(
    all,
    ref.read(launcherServiceProvider).platformKey,
  );
});

/// Folders the user added for the emulator scan (desktop).
final emulatorSearchRootsProvider = FutureProvider<List<String>>(
  (ref) async => parseSearchRoots(
    await ref.watch(databaseProvider).getSetting(emulatorSearchRootsSettingKey),
  ),
);

final emulatorInstallStatusProvider = FutureProvider<Map<String, bool>>((
  ref,
) async {
  final emulators = await ref.watch(emulatorsConfigProvider.future);
  return ref.read(launcherServiceProvider).checkInstalled(emulators);
});

final allGamesStreamProvider = StreamProvider<List<Game>>(
  (ref) => ref.watch(databaseProvider).watchAllGames(),
);

/// Systems that have at least one ROM in the library.
final systemsWithGamesProvider = Provider<List<SystemConfig>>((ref) {
  final systems =
      ref.watch(systemsConfigProvider).value ?? const <SystemConfig>[];
  final games = ref.watch(allGamesStreamProvider).value ?? const <Game>[];
  final ids = {for (final g in games) g.systemId};
  return systems.where((s) => ids.contains(s.id)).toList();
});

/// `null` = All Games; otherwise one of the k*Filter constants or a SystemConfig.id.
final selectedSystemFilterProvider = StateProvider<String?>((ref) => null);
final searchQueryProvider = StateProvider<String>((ref) => '');
final controllerConfigProvider = StateProvider<ControllerConfig>(
  (ref) => const ControllerConfig(),
);
final appearanceProvider = StateProvider<AppearanceState>(
  (ref) => const AppearanceState(),
);

const _kAppearanceKey = 'appearance';

/// Loads the saved appearance on startup, then persists every change.
final appearancePersistenceProvider = FutureProvider<void>((ref) async {
  final db = ref.read(databaseProvider);
  final raw = await db.getSetting(_kAppearanceKey);
  if (raw != null) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      const d = AppearanceState();
      ref.read(appearanceProvider.notifier).state = AppearanceState(
        gridColumns: (m['gridColumns'] as int?)?.clamp(4, 6) ?? d.gridColumns,
        themeId: m['themeId'] as String? ?? d.themeId,
        showPlatformBadges:
            m['showPlatformBadges'] as bool? ?? d.showPlatformBadges,
        accentColor: Color(m['accent'] as int? ?? d.accentColor.toARGB32()),
        layoutMode: m['layoutMode'] as String? ?? d.layoutMode,
      );
    } catch (_) {
      // Corrupt saved value: keep defaults.
    }
  }
  ref.listen<AppearanceState>(appearanceProvider, (_, s) {
    db.setSetting(
      _kAppearanceKey,
      jsonEncode({
        'gridColumns': s.gridColumns,
        'themeId': s.themeId,
        'showPlatformBadges': s.showPlatformBadges,
        'accent': s.accentColor.toARGB32(),
        'layoutMode': s.layoutMode,
      }),
    );
  });
});

final filteredGamesProvider = Provider<AsyncValue<List<Game>>>((ref) {
  final gamesAsync = ref.watch(allGamesStreamProvider);
  final selected = ref.watch(selectedSystemFilterProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final members =
      ref.watch(collectionMembersProvider).value ?? const <int, Set<int>>{};

  return gamesAsync.whenData((games) {
    final result = games.where((game) {
      final matchesSystem = switch (selected) {
        null => true,
        kFavoritesFilter => game.isFavorite,
        kRecentFilter => game.lastPlayedAt != null,
        kUnplayedFilter => game.playCount == 0,
        final String s when s.startsWith(kCollectionPrefix) =>
          (members[int.tryParse(s.substring(kCollectionPrefix.length))] ??
                  const {})
              .contains(game.id),
        _ => game.systemId == selected,
      };
      final matchesQuery =
          query.isEmpty || game.title.toLowerCase().contains(query);
      return matchesSystem && matchesQuery;
    }).toList();
    if (selected == kRecentFilter) {
      result.sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    }
    return result;
  });
});

final collectionsStreamProvider = StreamProvider<List<Collection>>(
  (ref) => ref.watch(databaseProvider).watchCollections(),
);
final collectionMembersProvider = StreamProvider<Map<int, Set<int>>>(
  (ref) => ref.watch(databaseProvider).watchCollectionMembers(),
);

final audioInitProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  final sfx = await db.getSetting('sfx_enabled');
  final bgm = await db.getSetting('bgm_enabled');
  final path = await db.getSetting('bgm_path');
  AudioService.instance.sfxEnabled = sfx != 'false';
  await AudioService.instance.configureBgm(enabled: bgm == 'true', path: path);
});

final rootRomPathProvider = FutureProvider<String?>(
  (ref) => ref.watch(databaseProvider).getSetting('root_rom_path'),
);

final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  final flag = await ref
      .watch(databaseProvider)
      .getSetting('onboarding_complete');
  return flag == 'true';
});
