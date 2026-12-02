import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

/// Placeholder hook for analog-stick focus navigation.
/// Android already maps the D-pad to arrow keys (handled by Flutter focus traversal).
/// Feed stick axis values in with [AnalogStickNavigatorState.onAxis]
/// (e.g. from the `gamepads` package) to get directional focus moves past the deadzone.
class AnalogStickNavigator extends ConsumerStatefulWidget {
  final Widget child;
  const AnalogStickNavigator({super.key, required this.child});

  @override
  ConsumerState<AnalogStickNavigator> createState() =>
      AnalogStickNavigatorState();
}

class AnalogStickNavigatorState extends ConsumerState<AnalogStickNavigator> {
  Timer? _repeat;
  bool _armed = true;

  void onAxis(double x, double y) {
    final dz = ref.read(controllerConfigProvider).analogDeadzone;
    if (x.abs() < dz && y.abs() < dz) {
      _armed = true;
      _repeat?.cancel();
      return;
    }
    if (!_armed) return;
    _armed = false;
    final dir = x.abs() > y.abs()
        ? (x > 0 ? TraversalDirection.right : TraversalDirection.left)
        : (y > 0 ? TraversalDirection.down : TraversalDirection.up);
    FocusManager.instance.primaryFocus?.focusInDirection(dir);
    _repeat?.cancel();
    _repeat = Timer(const Duration(milliseconds: 220), () => _armed = true);
  }

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
