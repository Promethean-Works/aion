import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class ControllerMapperScreen extends ConsumerStatefulWidget {
  const ControllerMapperScreen({super.key});
  @override
  ConsumerState<ControllerMapperScreen> createState() =>
      _ControllerMapperScreenState();
}

class _ControllerMapperScreenState
    extends ConsumerState<ControllerMapperScreen> {
  String _lastKey = 'Press any gamepad button to test...';

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(controllerConfigProvider);
    final accent = Theme.of(context).colorScheme.primary;

    Widget tile(
      String title,
      String? sub,
      String value, {
      VoidCallback? onTap,
      bool autofocus = false,
      IconData? icon,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GamepadFocusCard(
          autofocus: autofocus,
          accentColor: accent,
          onActivate: onTap ?? () {},
          child: ListTile(
            leading: icon == null ? null : Icon(icon, color: Colors.white70),
            title: Text(title, style: const TextStyle(fontSize: 18)),
            subtitle: sub == null
                ? null
                : Text(sub, style: const TextStyle(color: Colors.white54)),
            trailing: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: accent,
                fontSize: 16,
              ),
            ),
          ),
        ),
      );
    }

    return Focus(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent) {
          setState(
            () => _lastKey = event.logicalKey.keyLabel.isEmpty
                ? event.logicalKey.debugName ?? 'Unknown'
                : event.logicalKey.keyLabel,
          );
        }
        return KeyEventResult.ignored;
      },
      child: AionScaffold(
        title: 'Controller & Hotkey Mapper',
        extraBindings: {
          const SingleActivator(LogicalKeyboardKey.gameButtonY): () =>
              ref.read(controllerConfigProvider.notifier).state =
                  const ControllerConfig(),
        },
        legend: const [
          LegendPrompt(buttonLabel: 'A', actionLabel: 'Toggle / Adjust'),
          LegendPrompt(buttonLabel: 'Y', actionLabel: 'Reset Defaults'),
          LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
        ],
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: context.aion.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.gamepad_rounded, size: 96, color: accent),
                          const SizedBox(height: 16),
                          const Text(
                            'LIVE INPUT TESTER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _lastKey,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 6,
                child: ListView(
                  children: [
                    const SectionLabel('Hotkeys & Inputs'),
                    tile(
                      'Analog Deadzone',
                      'Press A to cycle sensitivity threshold',
                      '${(config.analogDeadzone * 100).round()}%',
                      autofocus: true,
                      icon: Icons.tune,
                      onTap: () {
                        final next = config.analogDeadzone >= 0.75
                            ? 0.35
                            : double.parse(
                                (config.analogDeadzone + 0.10).toStringAsFixed(
                                  2,
                                ),
                              );
                        ref.read(controllerConfigProvider.notifier).state =
                            config.copyWith(analogDeadzone: next);
                      },
                    ),
                    tile(
                      'Face Button Layout',
                      'Toggle Xbox (A/B) and Nintendo (B/A) confirm style',
                      config.swapAcceptBack ? 'Nintendo (B/A)' : 'Xbox (A/B)',
                      icon: Icons.swap_horiz,
                      onTap: () =>
                          ref
                              .read(controllerConfigProvider.notifier)
                              .state = config.copyWith(
                            swapAcceptBack: !config.swapAcceptBack,
                          ),
                    ),
                    tile('Cycle System', null, 'L1 / R1', icon: Icons.repeat),
                    tile('Quick Options', null, 'Y', icon: Icons.settings),
                    tile(
                      'Power Menu',
                      null,
                      'SELECT',
                      icon: Icons.power_settings_new,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
