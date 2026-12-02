import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';
import '../widgets/add_to_collection_dialog.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/game_cover.dart';
import '../widgets/gamepad_focus_card.dart';

class _Entry {
  final String id, title, subtitle;
  final IconData icon;
  final Color color;
  final List<Game> games;
  final int? collectionId; // non-null for custom collections
  const _Entry(
    this.id,
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.games, {
    this.collectionId,
  });
}

class CollectionsScreen extends ConsumerStatefulWidget {
  const CollectionsScreen({super.key});
  @override
  ConsumerState<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends ConsumerState<CollectionsScreen> {
  int _focusedIndex = 0;
  List<_Entry> _entries = const [];

  Future<void> _create() async {
    final name = await promptForText(
      context,
      'New collection name',
      hint: 'e.g. RPG Backlog',
    );
    if (name != null && name.isNotEmpty)
      await ref.read(databaseProvider).createCollection(name);
  }

  Future<void> _deleteFocused() async {
    if (_focusedIndex >= _entries.length) return;
    final e = _entries[_focusedIndex];
    if (e.collectionId == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${e.title}"?'),
        content: const Text('Games stay in your library.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(databaseProvider).deleteCollection(e.collectionId!);
      setState(() => _focusedIndex = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final games = ref.watch(allGamesStreamProvider).value ?? const <Game>[];
    final cols =
        ref.watch(collectionsStreamProvider).value ?? const <Collection>[];
    final members =
        ref.watch(collectionMembersProvider).value ?? const <int, Set<int>>{};

    final recent = games.where((g) => g.lastPlayedAt != null).toList()
      ..sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    final entries = <_Entry>[
      _Entry(
        kFavoritesFilter,
        'Favorites',
        'Pinned across all systems',
        Icons.favorite_rounded,
        Colors.pinkAccent,
        games.where((g) => g.isFavorite).toList(),
      ),
      _Entry(
        kRecentFilter,
        'Recently Played',
        'Quick resume history',
        Icons.history_rounded,
        const Color(0xFF38BDF8),
        recent,
      ),
      _Entry(
        kUnplayedFilter,
        'Backlog / Never Played',
        '0 launches recorded',
        Icons.explore_rounded,
        Colors.purpleAccent,
        games.where((g) => g.playCount == 0).toList(),
      ),
      _Entry(
        'all',
        'Full Multi-System Vault',
        'Complete indexed library',
        Icons.grid_view_rounded,
        const Color(0xFF10B981),
        games,
      ),
      for (final c in cols)
        _Entry(
          '$kCollectionPrefix${c.id}',
          c.name,
          'Custom playlist',
          Icons.playlist_play_rounded,
          Colors.amberAccent,
          games
              .where((g) => (members[c.id] ?? const {}).contains(g.id))
              .toList(),
          collectionId: c.id,
        ),
    ];
    _entries = entries;

    return AionScaffold(
      title: 'Collections',
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonY): _create,
        const SingleActivator(LogicalKeyboardKey.gameButtonX): _deleteFocused,
      },
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Open Collection'),
        LegendPrompt(buttonLabel: 'Y', actionLabel: 'New Playlist'),
        LegendPrompt(buttonLabel: 'X', actionLabel: 'Delete Playlist'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: GridView.builder(
        padding: const EdgeInsets.all(24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.9,
          crossAxisSpacing: 18,
          mainAxisSpacing: 18,
        ),
        itemCount: entries.length + 1,
        itemBuilder: (_, i) {
          if (i == entries.length) {
            return Focus(
              onFocusChange: (f) {
                if (f) _focusedIndex = i;
              },
              child: GamepadFocusCard(
                onActivate: _create,
                child: Container(
                  color: context.aion.card,
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 40),
                      SizedBox(height: 6),
                      Text(
                        '+ Create New Collection',
                        style: TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final item = entries[i];
          return Focus(
            onFocusChange: (f) {
              if (f) _focusedIndex = i;
            },
            child: GamepadFocusCard(
              autofocus: i == 0,
              accentColor: item.color,
              onActivate: () {
                ref.read(selectedSystemFilterProvider.notifier).state =
                    item.id == 'all' ? null : item.id;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      item.color.withValues(alpha: 0.22),
                      context.aion.card,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(item.icon, color: item.color, size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: double.infinity,
                              child: Stack(
                                children: [
                                  for (
                                    var k = 0;
                                    k < item.games.take(4).length;
                                    k++
                                  )
                                    Positioned(
                                      left: k * 34.0,
                                      top: 0,
                                      bottom: 0,
                                      child: AspectRatio(
                                        aspectRatio: 0.72,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                          child: GameCover(
                                            coverPath: item.games[k].coverPath,
                                            title: item.games[k].title,
                                            color: item.color,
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
                    const SizedBox(height: 8),
                    Text(
                      '${item.title} (${item.games.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
