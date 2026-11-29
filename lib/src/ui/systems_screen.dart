import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/library.dart';

/// Home: horizontally swipeable system carousel, ES-DE style.
class SystemsScreen extends ConsumerWidget {
  const SystemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final systems = ref.watch(systemsProvider);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: PageView.builder(
          controller: PageController(viewportFraction: 0.85),
          itemCount: systems.length,
          itemBuilder: (_, i) {
            final s = systems[i];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 48),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => context.push('/system/${s.id}'),
                child: Ink(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.name,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(s.fullName),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
