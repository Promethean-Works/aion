import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../providers/app_providers.dart';
import '../services/emulator_launcher_service.dart';
import '../services/directory_picker.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class BiosRequirement {
  final String systemShortName;
  final String fileName;
  final String expectedMd5;
  final String description;
  const BiosRequirement({
    required this.systemShortName,
    required this.fileName,
    required this.expectedMd5,
    required this.description,
  });
}

enum BiosStatus { verified, hashMismatch, missing }

class CoreBiosManagerScreen extends ConsumerStatefulWidget {
  const CoreBiosManagerScreen({super.key});
  @override
  ConsumerState<CoreBiosManagerScreen> createState() =>
      _CoreBiosManagerScreenState();
}

class _CoreBiosManagerScreenState extends ConsumerState<CoreBiosManagerScreen> {
  // NOTE: PS2 and GBA hashes come from the original spec and are unverified.
  static const _requirements = [
    BiosRequirement(
      systemShortName: 'PS2',
      fileName: 'scph39001.bin',
      expectedMd5: 'd5ce2c7d119f563ce04bc04dbc3a323e',
      description: 'PlayStation 2 North America v7.0 BIOS',
    ),
    BiosRequirement(
      systemShortName: 'PS1',
      fileName: 'scph5501.bin',
      expectedMd5: '490f666e1afb15b7362b406ed1cea246',
      description: 'PlayStation 1 North America v3.0 BIOS',
    ),
    BiosRequirement(
      systemShortName: 'GBA',
      fileName: 'gba_bios.bin',
      expectedMd5: 'a860e8c0b6d573d191e4ec7db1b1e4f6',
      description: 'Game Boy Advance Official Boot ROM',
    ),
  ];

  String _biosDir = '/storage/emulated/0/RetroArch/system';
  Map<String, BiosStatus> _statuses = {};
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadAndVerify();
  }

  Future<void> _loadAndVerify() async {
    final saved = await ref.read(databaseProvider).getSetting('bios_dir_path');
    if (saved != null && saved.isNotEmpty) _biosDir = saved;
    await _verifyAll();
  }

  Future<void> _pickFolder() async {
    final pick = await pickDirectoryPath(
      context,
      dialogTitle: 'Select System / BIOS Directory',
    );
    final sel = pick.path;
    if (sel == null) return;
    await ref.read(databaseProvider).setSetting('bios_dir_path', sel);
    setState(() => _biosDir = sel);
    await _verifyAll();
  }

  Future<void> _verifyAll() async {
    setState(() => _checking = true);
    final results = <String, BiosStatus>{};
    for (final req in _requirements) {
      final file = File(p.join(_biosDir, req.fileName));
      try {
        if (!await file.exists()) {
          results[req.fileName] = BiosStatus.missing;
          continue;
        }
        final digest = await md5.bind(file.openRead()).first;
        results[req.fileName] =
            digest.toString().toLowerCase() == req.expectedMd5
            ? BiosStatus.verified
            : BiosStatus.hashMismatch;
      } catch (_) {
        results[req.fileName] = BiosStatus.missing;
      }
    }
    if (!mounted) return;
    setState(() {
      _statuses = results;
      _checking = false;
    });
  }

  Future<void> _downloadRetroArch() async {
    try {
      await AndroidEmulatorLauncherService.openRetroArchDirectDownload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the download page: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final emulators = ref.watch(emulatorsConfigProvider).value ?? const [];
    final cores = emulators
        .map((e) => e.android?.extras['LIBRETRO'])
        .whereType<Object>()
        .map((core) => p.basename(core.toString()))
        .toSet()
        .toList();

    return AionScaffold(
      title: 'Core & BIOS Manager',
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonX): _pickFolder,
      },
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Verify MD5'),
        LegendPrompt(buttonLabel: 'X', actionLabel: 'Scan BIOS Folder'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      trailing: Text(
        _biosDir,
        style: const TextStyle(fontSize: 12, color: Colors.white54),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: ListView(
                children: [
                  const SectionLabel('System BIOS verification (MD5)'),
                  for (var i = 0; i < _requirements.length; i++)
                    Builder(
                      builder: (_) {
                        final req = _requirements[i];
                        final st =
                            _statuses[req.fileName] ?? BiosStatus.missing;
                        final (label, color) = switch (st) {
                          BiosStatus.verified => (
                            'VERIFIED',
                            Colors.greenAccent,
                          ),
                          BiosStatus.hashMismatch => (
                            'MD5 MISMATCH',
                            Colors.orangeAccent,
                          ),
                          BiosStatus.missing => ('MISSING', Colors.amberAccent),
                        };
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GamepadFocusCard(
                            autofocus: i == 0,
                            accentColor: accent,
                            onActivate: _checking ? null : _verifyAll,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: accent.withValues(alpha: 0.18),
                                child: Text(
                                  req.systemShortName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: accent,
                                  ),
                                ),
                              ),
                              title: Text(
                                req.fileName,
                                style: const TextStyle(fontSize: 18),
                              ),
                              subtitle: Text(
                                req.description,
                                style: const TextStyle(color: Colors.white54),
                              ),
                              trailing: StatusChip(label, color),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, color: accent),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'RetroArch from Google Play can only read its own '
                              'folders, so Aion copies each ROM there before '
                              'launching. The build from retroarch.com can read '
                              'your ROM folder directly (no copy, and disc '
                              'images work). Either way, install each core '
                              'below in RetroArch > Online Updater > Core '
                              'Downloader; a missing core shows a black screen.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: GamepadFocusCard(
                      accentColor: accent,
                      onActivate: _downloadRetroArch,
                      child: ListTile(
                        leading: Icon(Icons.download_rounded, color: accent),
                        title: const Text(
                          'Download RetroArch (retroarch.com build)',
                          style: TextStyle(fontSize: 15),
                        ),
                        subtitle: const Text(
                          'Opens the APK download. Uninstall the Play Store '
                          'RetroArch first (its cores, config and saves are '
                          'removed with it).',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                    ),
                  ),
                  const SectionLabel('Configured Libretro cores (.so)'),
                  for (final core in cores)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GamepadFocusCard(
                        accentColor: accent,
                        onActivate: () {},
                        child: ListTile(
                          leading: Icon(Icons.extension_rounded, color: accent),
                          title: Text(
                            core,
                            style: const TextStyle(fontSize: 15),
                          ),
                          subtitle: const Text(
                            'Referenced in emulators.json',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
