import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/audio_service.dart';

/// Focusable, controller-friendly wrapper: glow + border when focused,
/// activates on A / Enter / Select / tap.
class GamepadFocusCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onActivate;
  final bool autofocus;
  final Color accentColor;
  final BorderRadius? borderRadius;
  final FocusNode? focusNode;

  const GamepadFocusCard({
    super.key,
    required this.child,
    this.onActivate,
    this.autofocus = false,
    this.accentColor = const Color(0xFF38BDF8),
    this.borderRadius,
    this.focusNode,
  });

  @override
  State<GamepadFocusCard> createState() => _GamepadFocusCardState();
}

class _GamepadFocusCardState extends State<GamepadFocusCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? BorderRadius.circular(14);
    final enabled = widget.onActivate != null;

    return FocusableActionDetector(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      enabled: enabled,
      onShowFocusHighlight: (v) {
        if (v) AudioService.instance.tick();
        setState(() => _focused = v);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.gameButtonA): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            AudioService.instance.confirm();
            widget.onActivate?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: widget.onActivate,
        child: AnimatedScale(
          scale: _focused ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: _focused ? widget.accentColor : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: widget.accentColor.withValues(alpha: 0.45),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Opacity(opacity: enabled ? 1 : 0.5, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
