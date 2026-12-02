import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/directory_picker.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';
import 'library_home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0; // 0 storage, 1 folder, 2 scan + emulators
  bool _storageGranted = false;
  String? _selectedFolder;
  bool _isScanning = false;
  int _scannedCount = 0;

  Future<void> _grantStorage() async {
    final granted = await ref
        .read(scannerServiceProvider)
        .requestStoragePermissions();
    if (!mounted) return;
    setState(() {
      _storageGranted = granted;
      if (granted) _step = 1;
    });
  }

  Future<void> _chooseRomFolder() async {
    final pick = await pickDirectoryPath(
      context,
      dialogTitle: 'Select Root ROMs Directory',
    );
    final dir = pick.path;
    if (dir == null) return;
    final db = ref.read(databaseProvider);
    await db.setSetting('root_rom_path', dir);
    setState(() {
      _selectedFolder = dir;
      _step = 2;
      _isScanning = true;
    });
    final systems = await ref.read(systemsConfigProvider.future);
    final report = await ref
        .read(scannerServiceProvider)
        .scanDirectory(rootRomDirectory: dir, systems: systems, database: db);
    if (!mounted) return;
    setState(() {
      _isScanning = false;
      _scannedCount = report.totalFound;
    });
  }

  Future<void> _finish() async {
    await ref.read(databaseProvider).setSetting('onboarding_complete', 'true');
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LibraryHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final emuStatus =
        ref.watch(emulatorInstallStatusProvider).value ?? const {};
    final emulators = ref.watch(emulatorsConfigProvider).value ?? const [];

    final (icon, heading, body, buttonLabel, action) = switch (_step) {
      0 => (
        Icons.sd_storage_rounded,
        'Grant All Files Access',
        'To scan and load your game library, AION requires permission to access your storage.',
        _storageGranted ? 'Permission Granted' : 'Grant Access',
        _grantStorage,
      ),
      1 => (
        Icons.folder_open_rounded,
        'Choose Root ROMs Folder',
        'Select the parent directory containing system subfolders (e.g. /ps2, /gc, /psp, /gba).',
        'Browse ROMs Directory',
        _chooseRomFolder,
      ),
      _ => (
        Icons.check_circle_rounded,
        _isScanning
            ? 'Scanning Library...'
            : 'Ready! Indexed $_scannedCount Games',
        'Folder: ${_selectedFolder ?? 'Default'}',
        'Launch AION Library',
        _isScanning ? null : _finish,
      ),
    };

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
          SystemNavigator.pop(),
      const SingleActivator(LogicalKeyboardKey.gameButtonY): _finish,
    };
    return CallbackShortcuts(
      bindings: bindings,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 20, 32, 12),
                child: Row(
                  children: [
                    const Icon(Icons.sports_esports_rounded, size: 30),
                    const SizedBox(width: 10),
                    const Text(
                      'AION Setup Wizard',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: LayoutBuilder(
                  builder: (context, c) => Row(
                    children: [
                      _StepPill(
                        maxWidth: (c.maxWidth - 48) / 3,
                        index: 1,
                        label: 'Storage Access',
                        active: _step >= 0,
                      ),
                      Expanded(child: _Connector(active: _step >= 1)),
                      _StepPill(
                        maxWidth: (c.maxWidth - 48) / 3,
                        index: 2,
                        label: 'ROMs Folder',
                        active: _step >= 1,
                      ),
                      Expanded(child: _Connector(active: _step >= 2)),
                      _StepPill(
                        maxWidth: (c.maxWidth - 48) / 3,
                        index: 3,
                        label: 'Emulator Check',
                        active: _step >= 2,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: SizedBox(
                      width: 600,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GamepadFocusCard(
                            key: ValueKey(_step),
                            autofocus: true,
                            accentColor: accent,
                            onActivate: action,
                            child: Container(
                              padding: const EdgeInsets.all(28),
                              color: context.aion.card,
                              child: Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 56,
                                    color: _step == 2
                                        ? Colors.greenAccent
                                        : accent,
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          heading,
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          body,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          buttonLabel,
                                          style: TextStyle(
                                            color: accent,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_step < 2)
                            const Text(
                              'This allows the frontend to detect and organize ROMs and bios files across your device.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white54),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final e in emulators)
                                  Chip(
                                    label: Text(e.displayName),
                                    avatar: Icon(
                                      emuStatus[e.id] == true
                                          ? Icons.check_circle
                                          : Icons.warning_amber_rounded,
                                      size: 18,
                                      color: emuStatus[e.id] == true
                                          ? Colors.greenAccent
                                          : Colors.amberAccent,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ControllerLegendBar(
                bindings: bindings,
                prompts: [
                  LegendPrompt(buttonLabel: 'A', actionLabel: 'Confirm'),
                  LegendPrompt(buttonLabel: 'Y', actionLabel: 'Skip Setup'),
                  LegendPrompt(buttonLabel: 'B', actionLabel: 'Exit'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  final bool active;
  const _Connector({required this.active});
  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    color: active ? const Color(0xFF38BDF8) : Colors.white12,
  );
}

class _StepPill extends StatelessWidget {
  final int index;
  final String label;
  final bool active;
  final double maxWidth;
  const _StepPill({
    required this.maxWidth,
    required this.index,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF38BDF8).withValues(alpha: 0.25)
            : context.aion.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: active ? const Color(0xFF38BDF8) : Colors.white12,
        ),
      ),
      child: Text(
        '$index. $label',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : Colors.white54,
        ),
      ),
    );
  }
}
