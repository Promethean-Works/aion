import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';
import '../providers/scraper_job_provider.dart';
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
  bool _screenScraper = false;
  bool _theGamesDb = true;
  bool _boxArt = true;
  bool _screenshots = false;
  bool _fanart = false;
  bool _synopsis = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final db = ref.read(databaseProvider);
    final v = await Future.wait([
      db.getSetting('scrape_screenscraper'),
      db.getSetting('scrape_thegamesdb'),
      db.getSetting('scrape_boxart'),
      db.getSetting('scrape_screenshots'),
      db.getSetting('scrape_fanart'),
      db.getSetting('scrape_synopsis'),
    ]);
    if (!mounted) return;
    setState(() {
      _screenScraper = v[0] == 'true';
      _theGamesDb = v[1] != 'false';
      _boxArt = v[2] != 'false';
      _screenshots = v[3] == 'true';
      _fanart = v[4] == 'true';
      _synopsis = v[5] != 'false';
    });
  }

  void _saveToggle(String key, bool value) {
    ref.read(databaseProvider).setSetting(key, '$value');
  }

  void _toggleScrape(List<Game> games) {
    final notifier = ref.read(scraperJobProvider.notifier);
    if (ref.read(scraperJobProvider).isRunning) {
      notifier.stop();
    } else {
      notifier.start(games);
    }
  }

  Future<void> _editKeys() async {
    final db = ref.read(databaseProvider);
    const sections = <(String, String, List<(String, String, bool)>)>[
      (
        'ScreenScraper',
        'Free account at screenscraper.fr. Dev ID/password are optional.',
        [
          ('ss_user', 'Username', false),
          ('ss_pass', 'Password', true),
          ('ss_devid', 'Dev ID', false),
          ('ss_devpassword', 'Dev password', true),
        ],
      ),
      (
        'TheGamesDB',
        'Request a key at thegamesdb.net.',
        [('tgdb_api_key', 'API key', true)],
      ),
    ];
    final ctrls = <String, TextEditingController>{};
    for (final s in sections) {
      for (final f in s.$3) {
        ctrls[f.$1] = TextEditingController(
          text: await db.getSetting(f.$1) ?? '',
        );
      }
    }
    if (!mounted) return;
    final revealed = <String>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final size = MediaQuery.sizeOf(ctx);
          return AlertDialog(
            insetPadding: const EdgeInsets.all(16),
            title: const Row(
              children: [
                Icon(Icons.vpn_key_rounded, color: Color(0xFF38BDF8)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Scraper API keys',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: (size.width - 80).clamp(280.0, 520.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in sections) ...[
                      Text(
                        s.$1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.$2,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final f in s.$3)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextField(
                            controller: ctrls[f.$1],
                            obscureText: f.$3 && !revealed.contains(f.$1),
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              labelText: f.$2,
                              isDense: true,
                              border: const OutlineInputBorder(),
                              suffixIcon: f.$3
                                  ? IconButton(
                                      icon: Icon(
                                        revealed.contains(f.$1)
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                      ),
                                      onPressed: () => setLocal(() {
                                        revealed.contains(f.$1)
                                            ? revealed.remove(f.$1)
                                            : revealed.add(f.$1);
                                      }),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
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
          );
        },
      ),
    );
    if (ok == true) {
      for (final e in ctrls.entries) {
        await db.setSetting(e.key, e.value.text.trim());
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('API keys saved')));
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
        ref.read(scraperJobProvider).latestGame ??
        games.firstWhere((g) => g.coverPath == null, orElse: () => games.first);
    final query = await promptForText(
      context,
      'Manual match for "${target.title}"',
      initial: target.title,
    );
    if (query == null || query.isEmpty || !mounted) return;
    final candidates = await ref
        .read(scraperJobProvider.notifier)
        .search(query, target.systemId);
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
        insetPadding: const EdgeInsets.all(16),
        title: Text(
          'Matches for "$query"',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: (MediaQuery.sizeOf(ctx).width - 80).clamp(280.0, 520.0),
          height: (MediaQuery.sizeOf(ctx).height - 220).clamp(120.0, 320.0),
          child: ListView(
            children: [
              for (var i = 0; i < candidates.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GamepadFocusCard(
                    autofocus: i == 0,
                    onActivate: () => Navigator.pop(ctx, candidates[i]),
                    child: ListTile(
                      title: Text(
                        candidates[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${candidates[i].releaseYear} • ${candidates[i].developer}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
    ref.read(scraperJobProvider.notifier).setLatest(picked, target);
  }

  @override
  Widget build(BuildContext context) {
    final games = ref.watch(allGamesStreamProvider).value ?? const <Game>[];
    final job = ref.watch(scraperJobProvider);
    final missing = games.where((g) => g.coverPath == null).length;
    final accent = Theme.of(context).colorScheme.primary;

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
        const SingleActivator(LogicalKeyboardKey.gameButtonA): _toggleStart,
        const SingleActivator(LogicalKeyboardKey.gameButtonX): () =>
            _manualMatch(games),
        const SingleActivator(LogicalKeyboardKey.gameButtonY): _editKeys,
      },
      legend: [
        LegendPrompt(
          buttonLabel: 'A',
          actionLabel: 'Start / Stop',
          onTap: () => _toggleScrape(games),
        ),
        const LegendPrompt(buttonLabel: 'X', actionLabel: 'Manual Match'),
        const LegendPrompt(buttonLabel: 'Y', actionLabel: 'API Keys'),
        const LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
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
                    onActivate: () => _toggleScrape(games),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      color: context.aion.card,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  job.isRunning
                                      ? 'Scraping (${job.processed} / ${job.total})'
                                      : 'Games missing box art: $missing / ${games.length}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: () => _toggleScrape(games),
                                icon: Icon(
                                  job.isRunning ? Icons.stop : Icons.play_arrow,
                                  size: 18,
                                ),
                                label: Text(job.isRunning ? 'Stop' : 'Start'),
                                style: const ButtonStyle(
                                  minimumSize: WidgetStatePropertyAll(
                                    Size(96, 48),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: job.total == 0
                                ? 0
                                : job.processed / job.total,
                            minHeight: 10,
                            borderRadius: BorderRadius.circular(8),
                            color: accent,
                            backgroundColor: Colors.white12,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            job.isRunning
                                ? job.stopRequested
                                      ? 'Stopping after this item...'
                                      : 'Fetching ${job.current}...'
                                : 'Press A or tap Start',
                            style: const TextStyle(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: context.aion.card,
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
                          toggle('ScreenScraper API', _screenScraper, (v) {
                            setState(() => _screenScraper = v);
                            _saveToggle('scrape_screenscraper', v);
                          }),
                          toggle('TheGamesDB', _theGamesDb, (v) {
                            setState(() => _theGamesDb = v);
                            _saveToggle('scrape_thegamesdb', v);
                          }),
                          toggle('Box Art', _boxArt, (v) {
                            setState(() => _boxArt = v);
                            _saveToggle('scrape_boxart', v);
                          }),
                          toggle('Screenshots', _screenshots, (v) {
                            setState(() => _screenshots = v);
                            _saveToggle('scrape_screenshots', v);
                          }),
                          toggle('Fanart', _fanart, (v) {
                            setState(() => _fanart = v);
                            _saveToggle('scrape_fanart', v);
                          }),
                          toggle('Synopsis', _synopsis, (v) {
                            setState(() => _synopsis = v);
                            _saveToggle('scrape_synopsis', v);
                          }),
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
              child: ClipRect(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.aion.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: job.latest == null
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
                              job.latest!.title,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${job.latest!.releaseYear} • ${job.latest!.developer}',
                              style: const TextStyle(color: Colors.white60),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Text(
                                  job.latest!.synopsis,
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
            ),
          ],
        ),
      ),
    );
  }

  void _toggleStart() {
    final games = ref.read(allGamesStreamProvider).value ?? const <Game>[];
    _toggleScrape(games);
  }
}
