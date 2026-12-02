import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';
import '../services/metadata_scraper_service.dart';
import '../widgets/add_to_collection_dialog.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class ScraperScreen extends ConsumerStatefulWidget {
  const ScraperScreen({super.key});
  @override
  ConsumerState<ScraperScreen> createState() => _ScraperScreenState();
}

class _ScraperScreenState extends ConsumerState<ScraperScreen> {
  bool _isRunning = false;
  int _processed = 0;
  int _total = 0;
  String _current = '';
  ScrapeCandidate? _latest;
  Game? _latestGame;
  bool _screenScraper = false;
  bool _theGamesDb = true;
  bool _boxArt = true;
  bool _screenshots = false;
  bool _fanart = false;
  bool _synopsis = true;

  Future<void> _scrape(List<Game> games) async {
    final targets = games.where((g) => g.coverPath == null).toList();
    if (targets.isEmpty) return;
    setState(() {
      _isRunning = true;
      _processed = 0;
      _total = targets.length;
    });
    final scraper = ref.read(scraperServiceProvider);
    final db = ref.read(databaseProvider);

    for (final game in targets) {
      if (!mounted || !_isRunning) break;
      setState(() => _current = game.title);
      final candidates = await _search(game.title, game.systemId);
      if (candidates.isNotEmpty) {
        final best = candidates.first;
        await scraper.applyCandidateToGame(
          game: game,
          candidate: best,
          database: db,
        );
        if (mounted) {
          setState(() {
            _latest = best;
            _latestGame = game;
          });
        }
      }
      if (mounted) setState(() => _processed++);
    }
    if (mounted) setState(() => _isRunning = false);
  }

  Future<List<ScrapeCandidate>> _search(String title, String systemId) async {
    final scraper = ref.read(scraperServiceProvider);
    final db = ref.read(databaseProvider);
    final results = <ScrapeCandidate>[];
    if (_screenScraper) {
      final creds = ScreenScraperCreds(
        await db.getSetting('ss_devid') ?? '',
        await db.getSetting('ss_devpassword') ?? '',
        await db.getSetting('ss_user') ?? '',
        await db.getSetting('ss_pass') ?? '',
      );
      final systems = await ref.read(systemsConfigProvider.future);
      final ssId = systems
          .where((s) => s.id == systemId)
          .firstOrNull
          ?.screenscraperId;
      results.addAll(
        await scraper.searchScreenScraper(
          gameTitle: title,
          screenscraperId: ssId,
          creds: creds,
        ),
      );
    }
    if (_theGamesDb) {
      final key = await db.getSetting('tgdb_api_key');
      results.addAll(
        await scraper.searchCandidates(
          gameTitle: title,
          systemId: systemId,
          apiKey: key,
        ),
      );
    }
    return results;
  }

  Future<void> _editKeys() async {
    final db = ref.read(databaseProvider);
    const keys = {
      'tgdb_api_key': 'TheGamesDB API key',
      'ss_devid': 'ScreenScraper dev ID',
      'ss_devpassword': 'ScreenScraper dev password',
      'ss_user': 'ScreenScraper username',
      'ss_pass': 'ScreenScraper password',
    };
    final ctrls = {
      for (final k in keys.keys)
        k: TextEditingController(text: await db.getSetting(k) ?? ''),
    };
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scraper API keys'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in keys.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: ctrls[e.key],
                      obscureText: e.key.contains('pass'),
                      decoration: InputDecoration(labelText: e.value),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      for (final e in ctrls.entries) {
        await db.setSetting(e.key, e.value.text.trim());
      }
    }
    for (final c in ctrls.values) {
      c.dispose();
    }
  }

  /// Manual match: pick a game, edit the search text, choose a candidate, apply it.
  Future<void> _manualMatch(List<Game> games) async {
    if (games.isEmpty) return;
    final target =
        _latestGame ??
        games.firstWhere((g) => g.coverPath == null, orElse: () => games.first);
    final query = await promptForText(
      context,
      'Manual match for "${target.title}"',
      initial: target.title,
    );
    if (query == null || query.isEmpty || !mounted) return;
    final candidates = await _search(query, target.systemId);
    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No matches. Check API keys (Y) and the provider toggles.',
          ),
        ),
      );
      return;
    }
    final picked = await showDialog<ScrapeCandidate>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Matches for "$query"'),
        content: SizedBox(
          width: 520,
          height: 320,
          child: ListView(
            children: [
              for (var i = 0; i < candidates.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GamepadFocusCard(
                    autofocus: i == 0,
                    onActivate: () => Navigator.pop(ctx, candidates[i]),
                    child: ListTile(
                      title: Text(candidates[i].title),
                      subtitle: Text(
                        '${candidates[i].releaseYear} • ${candidates[i].developer}',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    await ref
        .read(scraperServiceProvider)
        .applyCandidateToGame(
          game: target,
          candidate: picked,
          database: ref.read(databaseProvider),
        );
    if (mounted) {
      setState(() {
        _latest = picked;
        _latestGame = target;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final games = ref.watch(allGamesStreamProvider).value ?? const <Game>[];
    final missing = games.where((g) => g.coverPath == null).length;
    const accent = Color(0xFF38BDF8);

    Widget toggle(String label, bool v, ValueChanged<bool> on) =>
        SwitchListTile(
          dense: true,
          title: Text(label),
          value: v,
          activeThumbColor: accent,
          onChanged: on,
        );

    return AionScaffold(
      title: 'Artwork & Metadata Scraper',
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonX): () =>
            _manualMatch(games),
        const SingleActivator(LogicalKeyboardKey.gameButtonY): _editKeys,
      },
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Start / Stop'),
        LegendPrompt(buttonLabel: 'X', actionLabel: 'Manual Match'),
        LegendPrompt(buttonLabel: 'Y', actionLabel: 'API Keys'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: ListView(
                children: [
                  GamepadFocusCard(
                    autofocus: true,
                    accentColor: accent,
                    onActivate: _isRunning
                        ? () => setState(() => _isRunning = false)
                        : () => _scrape(games),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      color: const Color(0xFF151C2C),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isRunning
                                ? 'Scraping ($_processed / $_total)'
                                : 'Games missing box art: $missing / ${games.length}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: _total == 0 ? 0 : _processed / _total,
                            minHeight: 10,
                            borderRadius: BorderRadius.circular(8),
                            color: accent,
                            backgroundColor: Colors.white12,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isRunning
                                ? 'Fetching $_current...'
                                : 'Press A to start',
                            style: const TextStyle(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: const Color(0xFF151C2C),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Scraper Settings',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          toggle(
                            'ScreenScraper API',
                            _screenScraper,
                            (v) => setState(() => _screenScraper = v),
                          ),
                          toggle(
                            'TheGamesDB',
                            _theGamesDb,
                            (v) => setState(() => _theGamesDb = v),
                          ),
                          toggle(
                            'Box Art',
                            _boxArt,
                            (v) => setState(() => _boxArt = v),
                          ),
                          toggle(
                            'Screenshots',
                            _screenshots,
                            (v) => setState(() => _screenshots = v),
                          ),
                          toggle(
                            'Fanart',
                            _fanart,
                            (v) => setState(() => _fanart = v),
                          ),
                          toggle(
                            'Synopsis',
                            _synopsis,
                            (v) => setState(() => _synopsis = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF151C2C),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: _latest == null
                    ? const Center(
                        child: Text(
                          'Start scraping to preview fetched artwork & synopses.',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Scraper Preview',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              const StatusChip(
                                'FETCHING SUCCEEDED',
                                Colors.greenAccent,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _latest!.title,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_latest!.releaseYear} • ${_latest!.developer}',
                            style: const TextStyle(color: Colors.white60),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Text(
                                _latest!.synopsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  height: 1.4,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
