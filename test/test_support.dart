import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/platform/emulator_launcher.dart';
import 'package:aion_launcher/providers/app_providers.dart';
import 'package:aion_launcher/services/background_scrape.dart';
import 'package:aion_launcher/services/emulator_launcher_service.dart';

/// Real sqlite IO and asset loading never complete reliably under FakeAsync,
/// so tests use a stub DB and config parsed straight from disk.
class StubDb implements AppDatabase {
  final List<Game> seed;
  StubDb(this.seed);

  @override
  Future<String?> getSetting(String key) async => null;
  @override
  Future<void> setSetting(String key, String value) async {}
  @override
  Stream<List<Game>> watchAllGames() => Stream.value(seed);
  @override
  Stream<List<Collection>> watchCollections() => Stream.value([]);
  @override
  Stream<Map<int, Set<int>>> watchCollectionMembers() => Stream.value({});
  @override
  Future<void> close() async {}
  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError('${i.memberName} not stubbed');
}

class _NoopBackgroundScrape extends BackgroundScrapeService {
  @override
  Future<void> start() async {}
  @override
  Future<void> cancel() async {}
}

Game testGame(
  int id,
  String sys,
  String title, {
  bool fav = false,
  int plays = 0,
  String year = '2005',
}) => Game(
  id: id,
  systemId: sys,
  title: title,
  filePath: '/storage/emulated/0/ROMs/$sys/$title.iso',
  releaseYear: year,
  developer: 'SCE Japan Studio',
  synopsis: 'An epic journey to revive a girl and defeat sixteen giant beasts.',
  isFavorite: fav,
  playCount: plays,
  lastPlayedAt: plays > 0 ? DateTime(2026, 11, 20) : null,
  sourceId: 'roms',
  isInstalled: true,
);

final testGames = [
  testGame(1, 'ps2', 'Shadow of the Colossus', fav: true, plays: 4),
  testGame(2, 'ps2', 'Resident Evil 4', plays: 1),
  testGame(3, 'ps2', 'Final Fantasy X'),
  testGame(4, 'gc', 'Metroid Prime', plays: 2, year: '2002'),
  testGame(5, 'psp', 'God of War: Chains of Olympus', fav: true),
  testGame(6, 'gba', 'Metroid Fusion', year: '2002'),
];

late List<SystemConfig> _systems;
late List<EmulatorProfile> _emulators;

/// Call from setUpAll (real async works there).
Future<void> loadTestConfig() async {
  _systems =
      (jsonDecode(await File('assets/config/systems.json').readAsString())
              as List)
          .map((e) => SystemConfig.fromJson(e as Map<String, dynamic>))
          .toList();
  _emulators =
      (jsonDecode(await File('assets/config/emulators.json').readAsString())
              as List)
          .map((e) => EmulatorProfile.fromJson(e as Map<String, dynamic>))
          .toList();
}

List<Override> testOverrides({
  List<Game>? games,
  AppDatabase? database,
  EmulatorLauncher? launcher,
}) => [
  databaseProvider.overrideWithValue(database ?? StubDb(games ?? testGames)),
  // No store sync in widget tests: the host may have Steam installed.
  librarySourcesProvider.overrideWithValue(const []),
  // The goldens depict the Android app, whatever the test host is.
  launcherServiceProvider.overrideWithValue(
    launcher ?? AndroidEmulatorLauncherService(),
  ),
  systemsConfigProvider.overrideWith((ref) async => _systems),
  // Same filter as the real provider; the goldens depict the Android app.
  emulatorsConfigProvider.overrideWith(
    (ref) async => emulatorsForPlatform(_emulators, 'android'),
  ),
  onboardingCompleteProvider.overrideWith((ref) async => true),
  rootRomPathProvider.overrideWith((ref) async => '/storage/emulated/0/ROMs'),
  backgroundScrapeServiceProvider.overrideWithValue(_NoopBackgroundScrape()),
  emulatorInstallStatusProvider.overrideWith(
    (ref) async => {
      'nethersx2': true,
      'dolphin_gc': true,
      'ppsspp': true,
      'retroarch_mgba': false,
    },
  ),
];
