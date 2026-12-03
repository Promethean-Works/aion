import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../models/config_models.dart';
import '../platform/emulator_launcher.dart';
import '../providers/app_providers.dart';
import '../services/audio_service.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/game_cover.dart';
import '../widgets/gamepad_focus_card.dart';
import '../widgets/video_snap.dart';
import '../widgets/add_to_collection_dialog.dart';

class GameDetailScreen extends ConsumerStatefulWidget {
  final int gameId;
  const GameDetailScreen({super.key, required this.gameId});
  @override
  ConsumerState<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends ConsumerState<GameDetailScreen> {
  String? _error;

  Future<void> _play(
    Game game,
    List<SystemConfig> systems,
    List<EmulatorProfile> emus,
  ) async {
    AudioService.instance.launch();
    if (game.sourceId != romsSourceId) return _playStoreGame(game);
    final launcher = ref.read(launcherServiceProvider);
    final emu = launcher.resolveEmulator(
      game: game,
      systems: systems,
      emulators: emus,
    );
    if (emu == null) {
      setState(() => _error = 'No emulator configured for this system.');
      return;
    }
    final installed = (await launcher.checkInstalled([emu]))[emu.id] ?? false;
    if (!installed) {
      if (mounted) await _offerInstall(game, emu, emus);
      return;
    }
    try {
      await launcher.launchGame(
        game: game,
        emulator: emu,
        database: ref.read(databaseProvider),
        systemExtensions:
            systems
                .where((s) => s.id == game.systemId)
                .firstOrNull
                ?.supportedExtensions ??
            const [],
      );
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (mounted)
        setState(() => _error = 'Could not launch ${emu.displayName}: $e');
    }
  }

  Future<void> _playStoreGame(Game game) async {
    try {
      await ref
          .read(librarySyncServiceProvider)
          .launch(
            game,
            ref.read(librarySourcesProvider),
            ref.read(databaseProvider),
          );
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not launch ${game.title}: $e');
      }
    }
  }

  Future<void> _offerInstall(
    Game game,
    EmulatorProfile emu,
    List<EmulatorProfile> emus,
  ) async {
    final launcher = ref.read(launcherServiceProvider);
    final status = await launcher.checkInstalled(emus);
    final hasDownloadPage =
        emu.specFor(launcher.platformKey)?.downloadUrl != null;
    final alternatives = emus
        .where(
          (e) =>
              e.id != emu.id &&
              e.systemIds.contains(game.systemId) &&
              status[e.id] == true,
        )
        .toList();
    if (!mounted) return;
    final choice = await showDialog<Object>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('${emu.displayName} is not installed'),
        children: [
          // Android falls back to the Play Store; desktop needs a download URL.
          if (hasDownloadPage || launcher.platformKey == 'android')
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, 'install'),
              child: Text(
                hasDownloadPage ? 'Download page' : 'Find on Play Store',
              ),
            ),
          for (final alt in alternatives)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, alt),
              child: Text('Use installed ${alt.displayName}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (choice == 'install') {
      try {
        await launcher.openInstallPage(emu);
      } catch (e) {
        if (mounted) setState(() => _error = 'Could not open install page: $e');
      }
    } else if (choice is EmulatorProfile) {
      if (!mounted) return;
      await ref.read(databaseProvider).setEmulatorOverride(game.id, choice.id);
    }
  }

  /// Lets the user pick the emulator / RetroArch core, remembered either for
  /// this game only or for every game of the system.
  Future<void> _pickEmulator(
    Game game,
    SystemConfig? system,
    List<EmulatorProfile> emus,
    EmulatorProfile? current,
  ) async {
    final options = emus
        .where((e) => e.systemIds.contains(game.systemId))
        .toList();
    if (options.isEmpty) return;
    final db = ref.read(databaseProvider);
    final systemName = system?.shortName ?? 'system';
    var forSystem = false;
    final choice = await showDialog<Object>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SimpleDialog(
          title: const Text('Emulator / core'),
          children: [
            SwitchListTile(
              title: Text(
                forSystem ? 'Apply to all $systemName games' : 'This game only',
              ),
              value: forSystem,
              onChanged: (v) => setLocal(() => forSystem = v),
            ),
            for (final e in options)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, e),
                child: Row(
                  children: [
                    Expanded(child: Text(e.displayName)),
                    if (e.id == current?.id) const Icon(Icons.check, size: 18),
                  ],
                ),
              ),
            if (game.emulatorOverrideId != null)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, 'clear'),
                child: Text(
                  'Clear this game\'s override',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'clear') {
      await db.setEmulatorOverride(game.id, null);
    } else if (choice is EmulatorProfile) {
      if (forSystem) {
        // The system default now covers this game; drop any per-game override.
        await db.setSystemEmulator(game.systemId, choice.id);
        await db.setEmulatorOverride(game.id, null);
        ref.invalidate(systemsConfigProvider);
      } else {
        await db.setEmulatorOverride(game.id, choice.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final games = ref.watch(allGamesStreamProvider).value ?? const <Game>[];
    final systems =
        ref.watch(systemsConfigProvider).value ?? const <SystemConfig>[];
    final emus =
        ref.watch(emulatorsConfigProvider).value ?? const <EmulatorProfile>[];
    final game = games.where((g) => g.id == widget.gameId).firstOrNull;
    if (game == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final system = systems.where((s) => s.id == game.systemId).firstOrNull;
    final color = system?.accentColor ?? accent;
    final emu = ref
        .read(launcherServiceProvider)
        .resolveEmulator(game: game, systems: systems, emulators: emus);
    final db = ref.read(databaseProvider);
    final cover = game.coverPath;

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
          Navigator.of(context).maybePop(),
      const SingleActivator(LogicalKeyboardKey.gameButtonY): () =>
          db.toggleFavorite(game.id, game.isFavorite),
    };
    return CallbackShortcuts(
      bindings: bindings,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (cover != null && File(cover).existsSync())
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Image.file(File(cover), fit: BoxFit.cover),
              )
            else
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: 0.35),
                      const Color(0xFF0B0F19),
                    ],
                  ),
                ),
              ),
            Container(color: Colors.black.withValues(alpha: 0.55)),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Image.asset(
                        'assets/images/aion-wordmark.png',
                        height: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          AspectRatio(
                            aspectRatio: 0.72,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: GameCover(
                                coverPath: cover,
                                title: game.title,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 48),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SingleChildScrollView(
                                clipBehavior: Clip.none,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      game.title,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 44,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        _Chip(game.releaseYear),
                                        _Chip(game.developer),
                                        _Chip('Played ${game.playCount}x'),
                                        if (system != null) _Chip(system.name),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      game.synopsis,
                                      maxLines: 6,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        height: 1.4,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ],
                                    if (findVideoSnap(game.filePath)
                                        case final v?) ...[
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        height: 150,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: VideoSnap(path: v),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 22),
                                    Wrap(
                                      spacing: 14,
                                      runSpacing: 12,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        GamepadFocusCard(
                                          autofocus: true,
                                          accentColor: accent,
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          onActivate: () =>
                                              _play(game, systems, emus),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 30,
                                              vertical: 16,
                                            ),
                                            color: const Color(0xFF0E2A47),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.play_arrow_rounded,
                                                  color: accent,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Play Game',
                                                  style: TextStyle(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (game.sourceId == romsSourceId)
                                          GamepadFocusCard(
                                            accentColor: accent,
                                            borderRadius: BorderRadius.circular(
                                              30,
                                            ),
                                            onActivate: () => _pickEmulator(
                                              game,
                                              system,
                                              emus,
                                              emu,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 26,
                                                    vertical: 16,
                                                  ),
                                              color: context.aion.cardAlt,
                                              child: Text(
                                                emu?.displayName ??
                                                    'No emulator',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ),
                                          ),
                                        GamepadFocusCard(
                                          accentColor: accent,
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          onActivate: () => db.toggleFavorite(
                                            game.id,
                                            game.isFavorite,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(16),
                                            color: context.aion.cardAlt,
                                            child: Icon(
                                              game.isFavorite
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: game.isFavorite
                                                  ? Colors.pinkAccent
                                                  : Colors.white70,
                                            ),
                                          ),
                                        ),
                                        GamepadFocusCard(
                                          accentColor: accent,
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          onActivate: () =>
                                              showAddToCollectionDialog(
                                                context,
                                                ref,
                                                game,
                                              ),
                                          child: Container(
                                            padding: const EdgeInsets.all(16),
                                            color: context.aion.cardAlt,
                                            child: const Icon(
                                              Icons.playlist_add,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ControllerLegendBar(
                    bindings: bindings,
                    prompts: [
                      LegendPrompt(buttonLabel: 'A', actionLabel: 'Confirm'),
                      LegendPrompt(buttonLabel: 'Y', actionLabel: 'Favorite'),
                      LegendPrompt(
                        buttonLabel: 'B',
                        actionLabel: 'Back to Library',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white10,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white24),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, color: Colors.white70),
    ),
  );
}
