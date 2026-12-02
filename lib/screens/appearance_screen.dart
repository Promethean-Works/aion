import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

import 'package:file_picker/file_picker.dart';

import '../services/audio_service.dart';
import '../theme/aion_theme.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  static const _layouts = [
    ('grid', 'Cover Grid'),
    ('carousel', 'Carousel'),
    ('list', 'Compact List'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final theme = AionThemes.byId(s.themeId);
    final bg = theme.surfaces.background;
    final themeIdx = AionThemes.all.indexOf(theme);
    final paletteIdx = AionColors.palettes.indexOf(s.accentColor).clamp(0, 3);

    Widget tile(
      String title,
      String value,
      VoidCallback onTap, {
      bool autofocus = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GamepadFocusCard(
        autofocus: autofocus,
        accentColor: s.accentColor,
        onActivate: onTap,
        child: ListTile(
          title: Text(title, style: const TextStyle(fontSize: 18)),
          trailing: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: s.accentColor,
            ),
          ),
        ),
      ),
    );

    final layoutIdx = _layouts.indexWhere((l) => l.$1 == s.layoutMode);

    return AionScaffold(
      title: 'Theme & Appearance',
      background: bg,
      accent: s.accentColor,
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonY): () =>
            notifier.state = const AppearanceState(),
      },
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Toggle / Cycle'),
        LegendPrompt(buttonLabel: 'Y', actionLabel: 'Reset Theme'),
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
                  tile(
                    'Layout Mode',
                    _layouts[layoutIdx < 0 ? 0 : layoutIdx].$2,
                    () {
                      notifier.state = s.copyWith(
                        layoutMode:
                            _layouts[(layoutIdx + 1) % _layouts.length].$1,
                      );
                    },
                    autofocus: true,
                  ),
                  tile(
                    'Grid Density',
                    '${s.gridColumns} Columns',
                    () => notifier.state = s.copyWith(
                      gridColumns: s.gridColumns >= 6 ? 4 : s.gridColumns + 1,
                    ),
                  ),
                  tile(
                    'Theme Palette',
                    AionColors.paletteNames[paletteIdx],
                    () {
                      notifier.state = s.copyWith(
                        accentColor:
                            AionColors.palettes[(paletteIdx + 1) %
                                AionColors.palettes.length],
                      );
                    },
                  ),
                  tile(
                    'Color Theme',
                    theme.name,
                    () => notifier.state = s.copyWith(
                      themeId: AionThemes
                          .all[(themeIdx + 1) % AionThemes.all.length]
                          .id,
                    ),
                  ),
                  tile(
                    'Show Box Art Badges',
                    s.showPlatformBadges ? 'ON' : 'OFF',
                    () => notifier.state = s.copyWith(
                      showPlatformBadges: !s.showPlatformBadges,
                    ),
                  ),
                  tile(
                    'UI Sound Effects',
                    AudioService.instance.sfxEnabled ? 'ON' : 'OFF',
                    () async {
                      AudioService.instance.sfxEnabled =
                          !AudioService.instance.sfxEnabled;
                      await ref
                          .read(databaseProvider)
                          .setSetting(
                            'sfx_enabled',
                            '${AudioService.instance.sfxEnabled}',
                          );
                      notifier.state = s.copyWith(); // refresh
                    },
                  ),
                  tile(
                    'Background Music',
                    AudioService.instance.bgmEnabled ? 'ON' : 'OFF',
                    () async {
                      final db = ref.read(databaseProvider);
                      var path = AudioService.instance.bgmPath;
                      if (!AudioService.instance.bgmEnabled &&
                          (path == null || path.isEmpty)) {
                        final r = await FilePicker.pickFile(
                          type: FileType.audio,
                        );
                        path = r?.path;
                        if (path == null) return;
                        await db.setSetting('bgm_path', path);
                      }
                      final on = !AudioService.instance.bgmEnabled;
                      await db.setSetting('bgm_enabled', '$on');
                      await AudioService.instance.configureBgm(
                        enabled: on,
                        path: path,
                      );
                      notifier.state = s.copyWith();
                    },
                  ),
                  tile(
                    'Choose Music File',
                    AudioService.instance.bgmPath?.split('/').last ?? 'None',
                    () async {
                      final r = await FilePicker.pickFile(type: FileType.audio);
                      final path = r?.path;
                      if (path == null) return;
                      await ref
                          .read(databaseProvider)
                          .setSetting('bgm_path', path);
                      await AudioService.instance.configureBgm(
                        enabled: AudioService.instance.bgmEnabled,
                        path: path,
                      );
                      notifier.state = s.copyWith();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIVE PREVIEW (${s.gridColumns} COLUMNS)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: s.accentColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: s.gridColumns,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: s.gridColumns * 2,
                        itemBuilder: (_, i) {
                          final focused = i == 1;
                          return Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: theme.surfaces.card,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: focused ? s.accentColor : Colors.white12,
                                width: focused ? 2 : 1,
                              ),
                              boxShadow: focused
                                  ? [
                                      BoxShadow(
                                        color: s.accentColor.withValues(
                                          alpha: 0.45,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ]
                                  : const [],
                            ),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: s.showPlatformBadges
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black87,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'PS2',
                                        style: TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                          color: s.accentColor,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          );
                        },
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
