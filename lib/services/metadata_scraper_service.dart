import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import 'library_media_service.dart';

class ScrapeCandidate {
  final String title;
  final String releaseYear;
  final String developer;
  final String synopsis;
  final String? boxArtUrl;

  const ScrapeCandidate({
    required this.title,
    required this.releaseYear,
    required this.developer,
    required this.synopsis,
    this.boxArtUrl,
  });
}

class ScreenScraperCreds {
  final String devId, devPassword, user, password;
  const ScreenScraperCreds(
    this.devId,
    this.devPassword,
    this.user,
    this.password,
  );
  bool get valid => devId.isNotEmpty && devPassword.isNotEmpty;
}

class MetadataScraperService {
  /// ScreenScraper `jeuInfos.php` lookup by ROM name. Requires developer credentials
  /// (devid/devpassword issued by screenscraper.fr). Unverified against the live API.
  Future<List<ScrapeCandidate>> searchScreenScraper({
    required String gameTitle,
    required int? screenscraperId,
    required ScreenScraperCreds creds,
  }) async {
    final sysId = screenscraperId;
    if (sysId == null || !creds.valid) return const [];
    final uri = Uri.https('api.screenscraper.fr', '/api2/jeuInfos.php', {
      'devid': creds.devId,
      'devpassword': creds.devPassword,
      'softname': 'aion',
      'output': 'json',
      if (creds.user.isNotEmpty) 'ssid': creds.user,
      if (creds.password.isNotEmpty) 'sspassword': creds.password,
      'systemeid': '$sysId',
      'romnom': gameTitle,
    });
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return const [];
      final jeu =
          (jsonDecode(res.body) as Map<String, dynamic>)['response']?['jeu']
              as Map<String, dynamic>?;
      if (jeu == null) return const [];

      String? pick(
        dynamic list, {
        String langKey = 'langue',
        String lang = 'en',
      }) {
        if (list is! List || list.isEmpty) return null;
        final items = list.cast<Map<String, dynamic>>();
        final m =
            items.where((e) => e[langKey] == lang).firstOrNull ?? items.first;
        return m['text'] as String?;
      }

      final nom =
          pick(jeu['noms'], langKey: 'region', lang: 'us') ??
          pick(jeu['noms'], langKey: 'region', lang: 'wor') ??
          gameTitle;
      final date =
          pick(jeu['dates'], langKey: 'region', lang: 'us') ??
          pick(jeu['dates'], langKey: 'region', lang: 'wor') ??
          '';
      final medias =
          (jeu['medias'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      final art = medias
          .where(
            (m) =>
                m['type'] == 'box-2D' &&
                (m['region'] == 'us' ||
                    m['region'] == 'wor' ||
                    m['region'] == 'eu'),
          )
          .firstOrNull;
      return [
        ScrapeCandidate(
          title: nom,
          releaseYear: date.length >= 4 ? date.substring(0, 4) : 'Unknown',
          developer:
              (jeu['developpeur'] as Map?)?['text'] as String? ??
              'Unknown Studio',
          synopsis: pick(jeu['synopsis']) ?? 'No synopsis provided.',
          boxArtUrl: art?['url'] as String?,
        ),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<List<ScrapeCandidate>> searchCandidates({
    required String gameTitle,
    required String systemId,
    String? apiKey,
  }) async {
    if (apiKey == null || apiKey.isEmpty) {
      return [
        ScrapeCandidate(
          title: gameTitle,
          releaseYear: 'Unknown',
          developer: 'Unknown Studio',
          synopsis:
              'No scraper API key configured ($systemId). Add your TheGamesDB API key in Settings for live box art and synopses.',
        ),
      ];
    }

    final uri = Uri.https('api.thegamesdb.net', '/v1.1/Games/ByGameName', {
      'apikey': apiKey,
      'name': gameTitle,
      'fields': 'overview,developers,release_date',
      'include': 'boxart',
    });
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final gamesList =
          (decoded['data']?['games'] as List<dynamic>?) ?? const [];
      final baseUrl =
          decoded['include']?['boxart']?['base_url']?['medium'] as String?;
      final boxartMap =
          decoded['include']?['boxart']?['data'] as Map<String, dynamic>?;

      return gamesList.map((raw) {
        final map = raw as Map<String, dynamic>;
        final idStr = map['id'].toString();
        String? artUrl;
        if (baseUrl != null && boxartMap != null && boxartMap[idStr] is List) {
          final arts = (boxartMap[idStr] as List<dynamic>)
              .cast<Map<String, dynamic>>();
          final front = arts.where((a) => a['side'] == 'front').firstOrNull;
          if (front != null && front['filename'] != null) {
            artUrl = '$baseUrl${front['filename']}';
          }
        }
        final releaseDate = (map['release_date'] as String?) ?? '';
        return ScrapeCandidate(
          title: (map['game_title'] as String?) ?? gameTitle,
          releaseYear: releaseDate.length >= 4
              ? releaseDate.substring(0, 4)
              : 'Unknown',
          developer:
              'Publisher ID ${(map['developers'] as List?)?.firstOrNull ?? 'N/A'}',
          synopsis: (map['overview'] as String?) ?? 'No synopsis provided.',
          boxArtUrl: artUrl,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Downloads cover art, retrying once on network errors. Returns null when
  /// it still fails so the caller can keep the metadata and leave the cover
  /// empty (it is retried on the next scrape).
  Future<http.Response?> _downloadCover(String url) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 20));
      } on http.ClientException {
        // retry
      } on SocketException {
        // retry
      } on TimeoutException {
        // retry
      }
    }
    return null;
  }

  Future<void> applyCandidateToGame({
    required Game game,
    required ScrapeCandidate candidate,
    required AppDatabase database,
  }) async {
    String? savedCoverPath = game.coverPath;
    final root = await database.getSetting(LibraryMediaService.rootSettingKey);
    final media = LibraryMediaService();

    if (candidate.boxArtUrl != null) {
      final resp = await _downloadCover(candidate.boxArtUrl!);
      if (resp != null && resp.statusCode == 200) {
        // Prefer the ROM root so the cover survives an app reinstall.
        savedCoverPath = root == null
            ? null
            : await media.saveCover(
                root: root,
                filePath: game.filePath,
                bytes: resp.bodyBytes,
              );
        if (savedCoverPath == null) {
          final appDir = await getApplicationSupportDirectory();
          final coversDir = Directory(
            p.join(appDir.path, 'covers', game.systemId),
          );
          if (!await coversDir.exists()) {
            await coversDir.create(recursive: true);
          }
          final file = File(p.join(coversDir.path, '${game.id}.jpg'));
          await file.writeAsBytes(resp.bodyBytes);
          savedCoverPath = file.path;
        }
      }
    }

    await database.updateScrapedMetadata(
      gameId: game.id,
      coverPath: savedCoverPath,
      releaseYear: candidate.releaseYear,
      developer: candidate.developer,
      synopsis: candidate.synopsis,
    );

    if (root != null) {
      await media.saveMetadata(
        root: root,
        filePath: game.filePath,
        releaseYear: candidate.releaseYear,
        developer: candidate.developer,
        synopsis: candidate.synopsis,
      );
    }
  }
}
