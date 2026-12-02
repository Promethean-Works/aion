import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/services/library_media_service.dart';
import 'package:aion_launcher/services/rom_scanner_service.dart';

void main() {
  late Directory root;
  final media = LibraryMediaService();

  setUp(() async {
    root = await Directory.systemTemp.createTemp('aion_media_test');
  });
  tearDown(() => root.delete(recursive: true));

  test('cover lands where the scanner looks for it', () {
    final rom = p.join(root.path, 'ps2', 'sub', 'Game (USA).iso');
    expect(
      LibraryMediaService.coverFile(root.path, rom)!.path,
      p.join(root.path, 'ps2', 'media', 'covers', 'Game (USA).jpg'),
    );
    expect(
      LibraryMediaService.coverFile(root.path, '/elsewhere/a.iso'),
      isNull,
    );
  });

  test(
    'scraped cover and metadata survive a fresh database + rescan',
    () async {
      final rom = File(p.join(root.path, 'ps2', 'Game (USA).iso'))
        ..createSync(recursive: true);
      final system = SystemConfig.fromJson({
        'id': 'ps2',
        'name': 'PS2',
        'shortName': 'PS2',
        'accentColor': '#FF0000',
        'defaultEmulatorId': 'x',
        'folderNames': ['ps2'],
        'supportedExtensions': ['.iso'],
      });

      await media.saveCover(
        root: root.path,
        filePath: rom.path,
        bytes: [1, 2, 3],
      );
      await media.saveMetadata(
        root: root.path,
        filePath: rom.path,
        releaseYear: '2005',
        developer: 'Studio',
        synopsis: 'Great game',
      );

      // "Reinstall": brand new database, same ROM root.
      final db = AppDatabase.forExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      await RomScannerService().scanDirectory(
        rootRomDirectory: root.path,
        systems: [system],
        database: db,
      );

      final game = (await db.watchAllGames().first).single;
      expect(game.coverPath, isNotNull);
      expect(File(game.coverPath!).readAsBytesSync(), [1, 2, 3]);
      expect(game.releaseYear, '2005');
      expect(game.developer, 'Studio');
      expect(game.synopsis, 'Great game');
    },
  );

  test('restore does not overwrite metadata already present', () async {
    final rom = p.join(root.path, 'ps2', 'A.iso');
    await media.saveMetadata(
      root: root.path,
      filePath: rom,
      developer: 'Saved',
    );
    final db = AppDatabase.forExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertScannedGames([
      GamesCompanion.insert(systemId: 'ps2', title: 'A', filePath: rom),
    ]);
    await db.updateScrapedMetadata(
      gameId: (await db.watchAllGames().first).single.id,
      developer: 'Manual',
    );
    await media.restoreMetadata(root: root.path, database: db);
    expect((await db.watchAllGames().first).single.developer, 'Manual');
  });
}
