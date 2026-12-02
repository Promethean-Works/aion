import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../providers/app_providers.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class AchievementGameProgress {
  final String title;
  final String consoleName;
  final int unlocked;
  final int total;
  final bool hardcoreMastered;
  const AchievementGameProgress({
    required this.title,
    required this.consoleName,
    required this.unlocked,
    required this.total,
    required this.hardcoreMastered,
  });
  double get ratio => total == 0 ? 0.0 : (unlocked / total).clamp(0.0, 1.0);
}

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});
  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  String _username = 'Not signed in';
  int _totalPoints = 0;
  bool _syncing = false;
  String? _message;
  List<AchievementGameProgress> _progress = const [];

  @override
  void initState() {
    super.initState();
    _sync();
  }

  /// Uses RetroAchievements API_GetUserSummary. Needs `ra_username` and `ra_api_key` settings.
  Future<void> _sync() async {
    setState(() => _syncing = true);
    final db = ref.read(databaseProvider);
    final user = await db.getSetting('ra_username');
    final key = await db.getSetting('ra_api_key');
    if (user == null || key == null || user.isEmpty || key.isEmpty) {
      if (mounted) {
        setState(() {
          _syncing = false;
          _message = 'Set ra_username / ra_api_key in settings to sync RetroAchievements.';
        });
      }
      return;
    }
    try {
      final uri = Uri.https(
        'retroachievements.org',
        '/API/API_GetUserSummary.php',
        {'z': user, 'y': key, 'u': user, 'g': '10'},
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final recent = (json['RecentlyPlayed'] as List? ?? const [])
            .cast<Map<String, dynamic>>();
        final awarded =
            (json['Awarded'] as Map?)?.cast<String, dynamic>() ?? const {};
        final list = <AchievementGameProgress>[];
        for (final g in recent) {
          final a = awarded['${g['GameID']}'] as Map<String, dynamic>?;
          final total = (a?['NumPossibleAchievements'] as num?)?.toInt() ?? 0;
          final got = (a?['NumAchieved'] as num?)?.toInt() ?? 0;
          final hard = (a?['NumAchievedHardcore'] as num?)?.toInt() ?? 0;
          list.add(
            AchievementGameProgress(
              title: g['Title'] as String? ?? 'Unknown',
              consoleName: g['ConsoleName'] as String? ?? '',
              unlocked: got,
              total: total,
              hardcoreMastered: total > 0 && hard == total,
            ),
          );
        }
        if (mounted) {
          setState(() {
            _username = user;
            _totalPoints = (json['TotalPoints'] as num?)?.toInt() ?? 0;
            _progress = list;
            _message = null;
          });
        }
      } else if (mounted) {
        setState(
          () => _message = 'RetroAchievements returned HTTP ${res.statusCode}.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _message = 'Sync failed: $e');
    }
    if (mounted) setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final games = ref.watch(allGamesStreamProvider).value ?? const [];
    final plays = games.fold<int>(0, (s, g) => s + g.playCount);
    final mastered = _progress.where((g) => g.hardcoreMastered).length;

    return AionScaffold(
      title: 'RetroAchievements & Stats',
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonY): _sync,
      },
      legend: [
        const LegendPrompt(buttonLabel: 'A', actionLabel: 'View Trophies'),
        LegendPrompt(
          buttonLabel: 'Y',
          actionLabel: _syncing ? 'Syncing...' : 'Sync Profile',
        ),
        const LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: context.aion.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
        ),
        child: Text(
          '$_username • $_totalPoints pts • Hardcore Mode',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.amberAccent,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            child: Row(
              children: [
                _Stat('Total Launches', '$plays'),
                const SizedBox(width: 14),
                _Stat('Mastered Games', '$mastered'),
                const SizedBox(width: 14),
                _Stat('Indexed Titles', '${games.length}'),
              ],
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                _message!,
                style: const TextStyle(color: Colors.white60),
              ),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              itemCount: _progress.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final item = _progress[i];
                final c = item.hardcoreMastered ? Colors.amberAccent : accent;
                return GamepadFocusCard(
                  autofocus: i == 0,
                  accentColor: c,
                  onActivate: () {},
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    color: context.aion.card,
                    child: Row(
                      children: [
                        Icon(Icons.emoji_events_rounded, size: 34, color: c),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.title}  •  ${item.consoleName}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: item.ratio,
                                minHeight: 7,
                                borderRadius: BorderRadius.circular(6),
                                color: c,
                                backgroundColor: Colors.white10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Text(
                          item.hardcoreMastered
                              ? '100% Mastered'
                              : '${(item.ratio * 100).round()}% Complete',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: c,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.aion.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    ),
  );
}
