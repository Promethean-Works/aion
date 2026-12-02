import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

import '../database/app_database.dart';
import '../models/config_models.dart';
import 'library_media_service.dart';

class ScanReport {
  final int totalFound;
  final int m3uPlaylistsCreated;
  final Map<String, int> countsBySystem;
  final List<String> errors;

  const ScanReport({
    required this.totalFound,
    required this.m3uPlaylistsCreated,
    required this.countsBySystem,
    required this.errors,
  });
}

class RomScannerService {
  static final RegExp _tagStripRegex = RegExp(r'\s*[\(\[][^\)\]]*[\)\]]');
  static final RegExp _multiSpaceRegex = RegExp(r'\s{2,}');
  static final RegExp _discTagRegex = RegExp(
    r'[\(\[]\s*(?:disc|disk|cd)\s*(\d+)\s*(?:of\s*\d+)?\s*[\)\]]',
    caseSensitive: false,
  );

  Future<bool> requestStoragePermissions() async {
    if (!Platform.isAndroid) return true;
    if (await Permission.manageExternalStorage.isGranted) return true;
    if ((await Permission.manageExternalStorage.request()).isGranted)
      return true;
    return (await Permission.storage.request()).isGranted;
  }

  static String sanitizeTitle(String filename) {
    final baseName = p.basenameWithoutExtension(filename);
    final withoutTags = baseName.replaceAll(_tagStripRegex, '');
    return withoutTags.replaceAll(_multiSpaceRegex, ' ').trim();
  }

  Future<ScanReport> scanDirectory({
    required String rootRomDirectory,
    required List<SystemConfig> systems,
    required AppDatabase database,
  }) async {
    final rootDir = Directory(rootRomDirectory);
    if (!await rootDir.exists()) {
      return ScanReport(
        totalFound: 0,
        m3uPlaylistsCreated: 0,
        countsBySystem: const {},
        errors: ['Root ROM directory does not exist: $rootRomDirectory'],
      );
    }

    final entriesToUpsert = <GamesCompanion>[];
    final validPaths = <String>{};
    final countsBySystem = <String, int>{};
    final errors = <String>[];
    var m3uCreated = 0;

    final subDirs = <String, Directory>{};
    await for (final entity in rootDir.list(followLinks: false)) {
      if (entity is Directory) {
        subDirs[p.basename(entity.path).toLowerCase()] = entity;
      }
    }

    for (final system in systems) {
      var systemCount = 0;
      final matchedDirs = system.folderNames
          .map((alias) => subDirs[alias.toLowerCase()])
          .whereType<Directory>()
          .toList();

      for (final sysDir in matchedDirs) {
        final singleDiscFiles = <File>[];
        final multiDiscGroups = <String, List<(int, File)>>{};

        try {
          await for (final entity in sysDir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is! File) continue;
            final fileName = p.basename(entity.path);
            if (fileName.startsWith('.')) continue;
            final ext = p.extension(fileName).toLowerCase();
            if (ext == '.m3u') continue; // rebuilt from disc files
            if (!system.supportedExtensions.contains(ext) && ext != '.zip')
              continue;

            final discMatch = _discTagRegex.firstMatch(fileName);
            if (discMatch != null) {
              final discNum = int.tryParse(discMatch.group(1) ?? '1') ?? 1;
              multiDiscGroups
                  .putIfAbsent(sanitizeTitle(fileName), () => [])
                  .add((discNum, entity));
            } else {
              singleDiscFiles.add(entity);
            }
          }
        } catch (e) {
          errors.add('Error scanning ${sysDir.path}: $e');
          continue;
        }

        for (final entry in multiDiscGroups.entries) {
          final discs = entry.value..sort((a, b) => a.$1.compareTo(b.$1));
          if (discs.length == 1) {
            singleDiscFiles.add(discs.first.$2);
            continue;
          }
          final m3uFile = File(p.join(sysDir.path, '${entry.key}.m3u'));
          final lines = discs
              .map((d) => p.relative(d.$2.path, from: sysDir.path))
              .join('\n');
          try {
            await m3uFile.writeAsString('$lines\n');
          } catch (e) {
            errors.add('Could not write ${m3uFile.path}: $e');
            continue;
          }
          // The scraper names covers after the playlist; ES-style art uses
          // the first disc's name.
          final coverPath =
              await _findLocalCoverArt(sysDir.path, entry.key) ??
              await _findLocalCoverArt(
                sysDir.path,
                p.basenameWithoutExtension(discs.first.$2.path),
              );
          validPaths.add(m3uFile.path);
          systemCount++;
          m3uCreated++;
          entriesToUpsert.add(
            GamesCompanion(
              systemId: Value(system.id),
              title: Value(entry.key),
              filePath: Value(m3uFile.path),
              coverPath: Value(coverPath),
            ),
          );
        }

        for (final romFile in singleDiscFiles) {
          final rawBase = p.basenameWithoutExtension(romFile.path);
          final cleanTitle = sanitizeTitle(romFile.path);
          final coverPath = await _findLocalCoverArt(sysDir.path, rawBase);
          validPaths.add(romFile.path);
          systemCount++;
          entriesToUpsert.add(
            GamesCompanion(
              systemId: Value(system.id),
              title: Value(cleanTitle.isEmpty ? rawBase : cleanTitle),
              filePath: Value(romFile.path),
              coverPath: Value(coverPath),
            ),
          );
        }
      }
      countsBySystem[system.id] = systemCount;
    }

    await database.upsertScannedGames(entriesToUpsert);
    await database.deleteMissingGames(validPaths);
    try {
      await LibraryMediaService().restoreMetadata(
        root: rootRomDirectory,
        database: database,
      );
    } catch (e) {
      errors.add('Could not restore saved metadata: $e');
    }

    return ScanReport(
      totalFound: entriesToUpsert.length,
      m3uPlaylistsCreated: m3uCreated,
      countsBySystem: countsBySystem,
      errors: errors,
    );
  }

  Future<String?> _findLocalCoverArt(
    String systemDirPath,
    String rawBaseName,
  ) async {
    const coverFolders = ['media/covers', 'covers', 'images', 'boxart'];
    const imageExts = ['.png', '.jpg', '.jpeg', '.webp'];
    for (final folder in coverFolders) {
      for (final ext in imageExts) {
        final candidate = File(
          p.join(systemDirPath, folder, '$rawBaseName$ext'),
        );
        if (await candidate.exists()) return candidate.path;
      }
    }
    return null;
  }
}
