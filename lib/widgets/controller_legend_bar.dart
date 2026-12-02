import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One legend entry. [buttonLabel] is a gamepad button name: A, B, X, Y, L1,
/// R1, L2, R2, SELECT, START — or several joined by `/` (e.g. `L1 / R1`),
/// which renders one badge per button.
///
/// [onTap] makes the entry tappable on touch screens. When null, the bar tries
/// to resolve a callback from its `bindings` (so the same handler runs for
/// both the physical button and a tap).
class LegendPrompt {
  final String buttonLabel;
  final String actionLabel;
  final Color? badgeColor;
  final VoidCallback? onTap;
  const LegendPrompt({
    required this.buttonLabel,
    required this.actionLabel,
    this.badgeColor,
    this.onTap,
  });
}

LogicalKeyboardKey? _keyFor(String b) => switch (b.toUpperCase()) {
  'A' => LogicalKeyboardKey.gameButtonA,
  'B' => LogicalKeyboardKey.gameButtonB,
  'X' => LogicalKeyboardKey.gameButtonX,
  'Y' => LogicalKeyboardKey.gameButtonY,
  'L1' => LogicalKeyboardKey.gameButtonLeft1,
  'R1' => LogicalKeyboardKey.gameButtonRight1,
  'L2' => LogicalKeyboardKey.gameButtonLeft2,
  'R2' => LogicalKeyboardKey.gameButtonRight2,
  'SELECT' => LogicalKeyboardKey.gameButtonSelect,
  'START' => LogicalKeyboardKey.gameButtonStart,
  _ => null,
};

Color _faceColor(String b) => switch (b) {
  'A' => const Color(0xFF2FB344),
  'B' => const Color(0xFFE0373B),
  'X' => const Color(0xFF2F7BE0),
  'Y' => const Color(0xFFF0B71A),
  _ => const Color(0xFF3A4152),
};

class ControllerLegendBar extends StatelessWidget {
  final List<LegendPrompt> prompts;

  /// Optional key bindings of the host screen; used to make prompts tappable
  /// without repeating callbacks.
  final Map<ShortcutActivator, VoidCallback> bindings;

  const ControllerLegendBar({
    super.key,
    required this.prompts,
    this.bindings = const {},
  });

  VoidCallback? _resolve(LegendPrompt p, String button) {
    if (p.onTap != null) return p.onTap;
    final key = _keyFor(button);
    if (key == null) return null;
    for (final e in bindings.entries) {
      final a = e.key;
      if (a is SingleActivator && a.trigger == key) return e.value;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      width: double.infinity,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Color(0xCC0B0F19),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < prompts.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              _Prompt(
                prompt: prompts[i],
                resolve: (b) => _resolve(prompts[i], b),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Prompt extends StatefulWidget {
  final LegendPrompt prompt;
  final VoidCallback? Function(String button) resolve;
  const _Prompt({required this.prompt, required this.resolve});

  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.prompt;
    final buttons = p.buttonLabel.split('/').map((s) => s.trim()).toList();

    // One badge per button; each is tappable on its own when it has a handler.
    final badges = <Widget>[];
    for (var i = 0; i < buttons.length; i++) {
      final b = buttons[i];
      final cb = widget.resolve(b);
      if (i > 0) badges.add(const SizedBox(width: 4));
      badges.add(
        _tappable(
          cb,
          _GamepadBadge(label: b, color: p.badgeColor),
          pressed: _pressed,
        ),
      );
    }

    final text = Text(
      p.actionLabel,
      maxLines: 1,
      style: const TextStyle(fontSize: 15),
    );
    // Tapping the action text triggers the first resolvable button's handler.
    final textCb = buttons
        .map(widget.resolve)
        .whereType<VoidCallback>()
        .firstOrNull;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...badges,
        const SizedBox(width: 8),
        _tappable(textCb, text, pressed: _pressed),
      ],
    );
  }

  Widget _tappable(VoidCallback? cb, Widget child, {required bool pressed}) {
    if (cb == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: cb,
      // 48dp minimum touch target.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 80),
            opacity: pressed ? 0.55 : 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Draws a button the way it looks on a physical controller:
///  - A/B/X/Y: round, coloured face buttons
///  - L1/R1/L2/R2: shoulder bumpers/triggers (curved on the outer edge)
///  - SELECT/START: small oval system buttons
class _GamepadBadge extends StatelessWidget {
  final String label;
  final Color? color;
  const _GamepadBadge({required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final l = label.toUpperCase();
    if (l == 'A' || l == 'B' || l == 'X' || l == 'Y') return _face(l);
    if (l == 'L1' || l == 'R1' || l == 'L2' || l == 'R2') return _shoulder(l);
    if (l == 'SELECT' || l == 'START') return _system(l);
    return _generic(label);
  }

  Widget _face(String l) {
    final c = color ?? _faceColor(l);
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [
            Color.lerp(c, Colors.white, 0.25)!,
            c,
            Color.lerp(c, Colors.black, 0.25)!,
          ],
          stops: const [0, 0.6, 1],
        ),
        border: Border.all(color: const Color(0xFF0B0F19), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        l,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          height: 1,
          color: l == 'Y' ? const Color(0xFF3B2A00) : Colors.white,
        ),
      ),
    );
  }

  Widget _shoulder(String l) {
    final left = l.startsWith('L');
    final trigger = l.endsWith('2');
    const big = Radius.circular(14);
    const small = Radius.circular(4);
    return Container(
      width: 42,
      height: trigger ? 26 : 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          topLeft: left ? big : small,
          topRight: left ? small : big,
          bottomLeft: small,
          bottomRight: small,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A6278), Color(0xFF353B4C)],
        ),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        l,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          height: 1,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _system(String l) {
    return Container(
      width: 52,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFF2A3042),
        border: Border.all(color: Colors.white38),
      ),
      child: Text(
        l,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          height: 1,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _generic(String l) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? Colors.white24,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        l,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}
