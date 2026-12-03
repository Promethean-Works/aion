import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../platform/desktop_emulator_launcher.dart';
import '../providers/app_providers.dart';
import '../theme/aion_theme.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

/// Desktop only: folders Aion scans (a few levels deep) for emulators, such as
/// a Batocera/RetroBat/EmuDeck `emulators` share or a portable-apps folder.
class EmulatorFoldersScreen extends ConsumerStatefulWidget {
  const EmulatorFoldersScreen({super.key});
  @override
  ConsumerState<EmulatorFoldersScreen> createState() =>
      _EmulatorFoldersScreenState();
}

class _EmulatorFoldersScreenState extends ConsumerState<EmulatorFoldersScreen> {
  Future<void> _save(List<String> roots) async {
    await ref
        .read(databaseProvider)
        .setSetting(emulatorSearchRootsSettingKey, encodeSearchRoots(roots));
    ref.invalidate(emulatorSearchRootsProvider);
    ref.invalidate(emulatorInstallStatusProvider);
  }

  Future<void> _add(List<String> roots) async {
    final uri = await FilePicker.pickDirectory(
      dialogTitle: 'Select an emulators folder',
    );
    if (uri == null) return;
    final path = uri.toFilePath();
    if (!roots.contains(path)) await _save([...roots, path]);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final roots = ref.watch(emulatorSearchRootsProvider).value ?? const [];
    final status = ref.watch(emulatorInstallStatusProvider).value ?? const {};
    final emus = ref.watch(emulatorsConfigProvider).value ?? const [];
    final found = emus.where((e) => status[e.id] == true).length;
    final defaults = ref.read(launcherServiceProvider);

    return AionScaffold(
      title: 'Emulator Folders',
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Activate'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: ListView(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: context.aion.card,
                borderRadius: BorderRadius.circular(10),
                border: const Border(
                  left: BorderSide(color: Colors.orangeAccent, width: 4),
                ),
              ),
              child: Text(
                'Found $found of ${emus.length} emulators. Aion searches these '
                'folders (3 levels deep) after the emulator\'s usual install '
                'locations and PATH.',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SectionLabel('Your folders'),
            for (final r in roots)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GamepadFocusCard(
                  accentColor: accent,
                  onActivate: () => _save([...roots]..remove(r)),
                  child: ListTile(
                    title: Text(r, style: const TextStyle(fontSize: 18)),
                    subtitle: const Text(
                      'Activate to remove',
                      style: TextStyle(color: Colors.white54),
                    ),
                    trailing: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GamepadFocusCard(
                autofocus: true,
                accentColor: accent,
                onActivate: () => _add(roots),
                child: const ListTile(
                  title: Text('Add folder', style: TextStyle(fontSize: 18)),
                  trailing: Icon(Icons.create_new_folder_outlined),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GamepadFocusCard(
                accentColor: accent,
                onActivate: () => ref.invalidate(emulatorInstallStatusProvider),
                child: const ListTile(
                  title: Text('Rescan', style: TextStyle(fontSize: 18)),
                  trailing: Icon(Icons.refresh),
                ),
              ),
            ),
            const SectionLabel('Also searched automatically'),
            if (defaults is DesktopEmulatorLauncher)
              for (final d in defaults.defaultSearchRoots)
                Text(d, style: const TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}
