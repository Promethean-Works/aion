import 'package:material_ui/material_ui.dart';

class LegendPrompt {
  final String buttonLabel;
  final String actionLabel;
  final Color? badgeColor;
  const LegendPrompt({
    required this.buttonLabel,
    required this.actionLabel,
    this.badgeColor,
  });
}

Color _defaultBadge(String b) => switch (b) {
      'A' => const Color(0xFF22C55E),
      'B' => const Color(0xFFEF4444),
      'X' => const Color(0xFF3B82F6),
      'Y' => const Color(0xFFEAB308),
      _ => Colors.white24,
    };

class ControllerLegendBar extends StatelessWidget {
  final List<LegendPrompt> prompts;
  const ControllerLegendBar({super.key, required this.prompts});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Color(0xCC0B0F19),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          for (final p in prompts) ...[
            _Badge(label: p.buttonLabel, color: p.badgeColor ?? _defaultBadge(p.buttonLabel)),
            const SizedBox(width: 8),
            Text(p.actionLabel, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 28),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final pill = label.length > 1;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: pill ? 10 : 0),
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(pill ? 8 : 20),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}
