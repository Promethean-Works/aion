import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/config_models.dart';
import '../providers/app_providers.dart';
import '../services/directory_picker.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/emulator_executable_dialog.dart';
import '../widgets/gamepad_focus_card.dart';
import 'achievements_screen.dart';
import 'appearance_screen.dart';
import 'collections_screen.dart';
import 'controller_mapper_screen.dart';
import 'core_bios_manager_screen.dart';
import 'emulator_folders_screen.dart';
import 'saf_manager_screen.dart';
import 'folder_mapping_screen.dart';
import 'save_sync_screen.dart';
import 'scraper_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _status = 'Ready to scan.';
  bool _scanning = false;

  Future<void> _pickRoot() async {
    final pick = await pickDirectoryPath(
      context,
      dialogTitle: 'Select Root ROMs Directory',
    );
    final dir = pick.path;
    if (dir == null) {
      if (pick.error != null) {
        setState(() => _status = 'Could not open the folder picker.');
      }
      return;
    }
    await ref.read(databaseProvider).setSetting('root_rom_path', dir);
    ref.invalidate(rootRomPathProvider);
    await _rescan();
  }

  Future<void> _rescan() async {
    final root = await ref.read(databaseProvider).getSetting('root_rom_path');
    if (root == null) {
      setState(() => _status = 'Select a root ROMs directory first.');
      return;
    }
    setState(() {
      _scanning = true;
      _status = 'Scanning...';
    });
    final systems = await ref.read(systemsConfigProvider.future);
    final report = await ref
        .read(scannerServiceProvider)
        .scanDirectory(
          rootRomDirectory: root,
          systems: systems,
          database: ref.read(databaseProvider),
        );
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _status = report.errors.isEmpty
          ? 'Scan complete: ${report.totalFound} games indexed'
          : 'Scan finished with errors: ${report.errors.first}';
    });
  }

  /// One emulator line. On Android the "missing" chip opens the install page;
  /// on desktop the whole row is focusable and opens the program picker.
  Widget _emulatorRow(
    EmulatorProfile e,
    Map<String, bool> status, {
    required bool tappable,
  }) {
    final installed = status[e.id] == true;
    return Container(
      margin: tappable ? const EdgeInsets.only(bottom: 10) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.aion.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(e.displayName, style: const TextStyle(fontSize: 18)),
          ),
          if (installed)
            const StatusChip('INSTALLED', Colors.greenAccent)
          else if (tappable)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => ref.read(launcherServiceProvider).openInstallPage(e),
              child: const StatusChip('MISSING · GET', Colors.amberAccent),
            )
          else
            const StatusChip('MISSING · SET', Colors.amberAccent),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final root = ref.watch(rootRomPathProvider).value;
    final emus = ref.watch(emulatorsConfigProvider).value ?? const [];
    final status = ref.watch(emulatorInstallStatusProvider).value ?? const {};
    final desktop = ref.watch(launcherServiceProvider).platformKey != 'android';

    Widget row(
      String title,
      String? sub,
      VoidCallback? onTap, {
      bool autofocus = false,
      Widget? trailing,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GamepadFocusCard(
          autofocus: autofocus,
          accentColor: accent,
          onActivate: onTap,
          child: ListTile(
            title: Text(title, style: const TextStyle(fontSize: 18)),
            subtitle: sub == null
                ? null
                : Text(sub, style: const TextStyle(color: Colors.white54)),
            trailing: trailing ?? const Icon(Icons.chevron_right),
          ),
        ),
      );
    }

    void go(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    return AionScaffold(
      title: 'Library & Emulator Manager',
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Activate'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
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
                    child: Text(_status, style: const TextStyle(fontSize: 18)),
                  ),
                  const SectionLabel('Storage & ROM Scanner'),
                  row(
                    'Select Root ROMs Directory',
                    root ?? 'Not set',
                    _scanning ? null : _pickRoot,
                    autofocus: true,
                  ),
                  row(
                    'Rescan All Configured Systems',
                    'Recursively scans ROM extensions & strips region tags via RegExp',
                    _scanning ? null : _rescan,
                    trailing: _scanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                  ),
                  row(
                    'System Folder Mapping & Launcher Mode',
                    'Configured subfolders per system',
                    () => go(const FolderMappingScreen()),
                  ),
                  if (!Platform.isAndroid)
                    row(
                      'Emulator Folders',
                      'Where Aion looks for installed emulators',
                      () => go(const EmulatorFoldersScreen()),
                    ),
                  const SectionLabel('Tools'),
                  row(
                    'Artwork & Metadata Scraper',
                    null,
                    () => go(const ScraperScreen()),
                  ),
                  row(
                    'Controller & Hotkey Mapper',
                    null,
                    () => go(const ControllerMapperScreen()),
                  ),
                  row(
                    'Core & BIOS Manager',
                    null,
                    () => go(const CoreBiosManagerScreen()),
                  ),
                  row(
                    'RetroAchievements & Stats',
                    null,
                    () => go(const AchievementsScreen()),
                  ),
                  row(
                    'Collections & Smart Playlists',
                    null,
                    () => go(const CollectionsScreen()),
                  ),
                  row(
                    'Theme & Appearance',
                    null,
                    () => go(const AppearanceScreen()),
                  ),
                  row(
                    'Cloud Save & State Sync',
                    null,
                    () => go(const SaveSyncScreen()),
                  ),
                  row(
                    'Scoped Storage (SAF)',
                    null,
                    () => go(const SafManagerScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: ListView(
                children: [
                  SectionLabel(
                    desktop
                        ? 'Configured Emulators'
                        : 'Configured Emulators (installed_apps check)',
                  ),
                  for (final e in emus)
                    desktop
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GamepadFocusCard(
                              accentColor: accent,
                              borderRadius: BorderRadius.circular(12),
                              onActivate: () =>
                                  showEmulatorExecutableDialog(context, e),
                              child: _emulatorRow(e, status, tappable: false),
                            ),
                          )
                        : _emulatorRow(e, status, tappable: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
