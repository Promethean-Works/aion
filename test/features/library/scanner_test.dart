import 'package:aion/core/platform/storage/fake_saf_platform.dart';
import 'package:aion/features/library/data/db/app_database.dart';
import 'package:aion/features/library/data/library_providers.dart' as providers;
import 'package:aion/features/library/data/library_repository.dart';
import 'package:aion/features/library/data/library_scan_service.dart';
import 'package:aion/features/library/domain/catalogue.dart';
import 'package:aion/features/library/domain/scanner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const tree =
    'content://com.android.externalstorage.documents/tree/primary%3ARoms';

Map<String, Object?> sys(
  String id,
  List<String> ext, {
  List<String>? folders,
}) => {
  'id': id,
  'name': id,
  'manufacturer': 'x',
  'group': 'other',
  'extensions': ext,
  'emulators': <String>[],
  'folders': ?folders,
};

Catalogue cat() => Catalogue.fromJson({
  'emulators': [
    {
      'id': 'e',
      'name': 'E',
      'kind': 'standalone',
      'packageNames': ['p'],
      'launch': <String, Object?>{},
      'status': 'stable',
    },
  ],
  'systems': [
    sys('nes', ['nes']),
    sys('psx', ['bin', 'cue', 'iso'], folders: ['playstation', 'ps1']),
    sys('saturn', ['bin', 'iso']),
    sys('psp', ['iso', 'cso'], folders: ['playstation portable']),
  ],
});

void main() {
  test('providers compile and wire up', () {
    expect(providers.libraryRepositoryProvider, isNotNull);
  });

  final scanner = LibraryScanner(cat());

  group('classify', () {
    test(
      'unique extension',
      () => expect(scanner.classify('a/mario.NES'), 'nes'),
    );
    test('unknown or missing extension', () {
      expect(scanner.classify('readme.txt'), isNull);
      expect(scanner.classify('noext'), isNull);
    });
    test('ambiguous extension resolved by folder id or alias', () {
      expect(scanner.classify('saturn/game.bin'), 'saturn');
      expect(scanner.classify('PS1/game.bin'), 'psx');
      expect(scanner.classify('x/Playstation Portable/g.iso'), 'psp');
    });
    test('ambiguous extension without a hint is skipped', () {
      expect(scanner.classify('misc/game.bin'), isNull);
      expect(scanner.classify('game.iso'), isNull);
    });
    test('hints matching two systems stay ambiguous', () {
      expect(scanner.classify('saturn/ps1/game.bin'), isNull);
    });
  });

  group('scan + store', () {
    late AppDatabase db;
    late LibraryRepository repo;
    late FakeSafPlatform saf;
    late LibraryScanService service;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = LibraryRepository(db);
      saf = FakeSafPlatform({
        tree: [
          'NES/mario.nes',
          'NES/zelda.nes',
          'saturn/nights.bin',
          'notes.txt',
        ],
      });
      service = LibraryScanService(
        saf: saf,
        scanner: scanner,
        repository: repo,
      );
    });
    tearDown(() => db.close());

    test('stores found games with derived paths', () async {
      expect(await service.scan(tree), 3);
      final nes = await repo.gamesFor('nes');
      expect(nes.map((g) => g.title), ['mario', 'zelda']);
      expect(nes.first.path, '/storage/emulated/0/Roms/NES/mario.nes');
      expect(nes.first.contentUri, '$tree/document/NES/mario.nes');
    });

    test(
      'rescan keeps favourites, adds new files, drops removed ones',
      () async {
        await service.scan(tree);
        final mario = (await repo.gamesFor('nes')).first;
        await repo.setFavourite(mario.id, favourite: true);

        saf.trees[tree] = ['NES/mario.nes', 'NES/metroid.nes'];
        await service.scan(tree);

        final nes = await repo.gamesFor('nes');
        expect(nes.map((g) => g.title), ['mario', 'metroid']);
        expect(nes.first.id, mario.id);
        expect(nes.first.favourite, isTrue);
        expect(await repo.gamesFor('saturn'), isEmpty);
      },
    );

    test('rescanning one root leaves other roots alone', () async {
      const other =
          'content://com.android.externalstorage.documents/tree/primary%3AMore';
      saf.trees[other] = ['mega.nes'];
      await service.scan(tree);
      await service.scan(other);
      saf.trees[other] = [];
      await service.scan(other);
      expect((await repo.gamesFor('nes')).length, 2);
    });
  });
}
