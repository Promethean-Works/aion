import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';

import 'controller_legend_bar.dart';
import 'gamepad_focus_card.dart';

/// Standard sub-screen frame: header (back + AION | title), body, legend bar.
/// B pops the route; [extraBindings] adds screen-specific buttons.
class AionScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<LegendPrompt> legend;
  final Map<ShortcutActivator, VoidCallback> extraBindings;
  final Color? background;
  final Color accent;
  final Widget? trailing;
  final bool showBack;

  const AionScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.legend,
    this.extraBindings = const {},
    this.background,
    this.accent = const Color(0xFF38BDF8),
    this.trailing,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
          Navigator.of(context).maybePop(),
      ...extraBindings,
    };
    return CallbackShortcuts(
      bindings: bindings,
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
                child: Row(
                  children: [
                    if (showBack) ...[
                      GamepadFocusCard(
                        accentColor: accent,
                        borderRadius: BorderRadius.circular(10),
                        onActivate: () => Navigator.of(context).maybePop(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          color: context.aion.card,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.arrow_back, size: 18),
                              SizedBox(width: 6),
                              Text('Back'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    const Text(
                      'AION',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(width: 1, height: 26, color: Colors.white24),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 12),
                      // Cap so long trailing content wraps instead of
                      // overflowing the header Row on small screens.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.45,
                        ),
                        child: trailing,
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(child: body),
              ControllerLegendBar(prompts: legend, bindings: bindings),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: Colors.white54,
        letterSpacing: 1,
      ),
    ),
  );
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip(this.label, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.6)),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
    ),
  );
}
