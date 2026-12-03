import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/app_providers.dart';
import '../widgets/add_to_collection_dialog.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

import 'package:path/path.dart' as p;

/// System Folder Mapping & Launcher Mode: which ROM subfolder names map to each system,
/// and which emulator each system launches by default.
class FolderMappingScreen extends ConsumerWidget {
  const FolderMappingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final systems = [
      for (final s in ref.watch(systemsConfigProvider).value ?? const [])
        if (!s.isStore) s,
    ];
    final emus = ref.watch(emulatorsConfigProvider).value ?? const [];
    final root = ref.watch(rootRomPathProvider).value;
    final accent = Theme.of(context).colorScheme.primary;

    return AionScaffold(
      title: 'System Folder Mapping & Launcher Mode',
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Edit Folder Names'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: systems.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final s = systems[i];
          final found =
              root != null &&
              s.folderNames.any((n) => Directory(p.join(root, n)).existsSync());
          final emu = emus
              .where((e) => e.id == s.defaultEmulatorId)
              .firstOrNull;
          return GamepadFocusCard(
            autofocus: i == 0,
            accentColor: s.accentColor,
            onActivate: () async {
              final v = await promptForText(
                context,
                'Folder names for ${s.shortName} (comma separated)',
                initial: s.folderNames.join(', '),
              );
              if (v == null) return;
              await ref.read(databaseProvider).setSetting('folders_${s.id}', v);
              ref.invalidate(systemsConfigProvider);
            },
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: s.accentColor.withValues(alpha: 0.25),
                child: Text(
                  s.shortName,
                  style: TextStyle(fontSize: 11, color: s.accentColor),
                ),
              ),
              title: Text(
                '${s.name}  →  ${s.folderNames.join(', ')}',
                style: const TextStyle(fontSize: 18),
              ),
              subtitle: Text(
                'Launches with ${emu?.displayName ?? 'nothing configured'} • ${s.supportedExtensions.join(' ')}',
                style: const TextStyle(color: Colors.white54),
              ),
              trailing: found
                  ? const StatusChip('FOLDER FOUND', Colors.greenAccent)
                  : StatusChip('NOT FOUND', accent),
            ),
          );
        },
      ),
    );
  }
}
