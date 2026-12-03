import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/config_models.dart';
import '../platform/desktop_emulator_launcher.dart';
import '../providers/app_providers.dart';

/// Opens the executable picker for a desktop emulator: shows what Aion will
/// launch and lets the user choose another program or go back to automatic
/// detection. Closing it leaves the install status refreshed.
///
/// [pickFile] returns the chosen path (null if cancelled); it defaults to the
/// system file dialog and is replaceable in tests.
Future<void> showEmulatorExecutableDialog(
  BuildContext context,
  EmulatorProfile emulator, {
  Future<String?> Function()? pickFile,
}) => showDialog<void>(
  context: context,
  builder: (_) => _EmulatorExecutableDialog(
    emulator: emulator,
    pickFile: pickFile ?? () => _pickWithSystemDialog(emulator),
  ),
);

Future<String?> _pickWithSystemDialog(EmulatorProfile emulator) async {
  final file = await FilePicker.pickFile(
    dialogTitle: 'Choose the ${emulator.displayName} program',
  );
  return file?.path;
}

class _EmulatorExecutableDialog extends ConsumerStatefulWidget {
  const _EmulatorExecutableDialog({
    required this.emulator,
    required this.pickFile,
  });
  final EmulatorProfile emulator;
  final Future<String?> Function() pickFile;

  @override
  ConsumerState<_EmulatorExecutableDialog> createState() =>
      _EmulatorExecutableDialogState();
}

class _EmulatorExecutableDialogState
    extends ConsumerState<_EmulatorExecutableDialog> {
  String? _chosen;
  String? _launches; // what Aion would run now; null = not found
  bool _loaded = false;

  String get _settingKey => emulatorExecutableSettingKey(widget.emulator.id);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final chosen = await ref.read(databaseProvider).getSetting(_settingKey);
    final launcher = ref.read(launcherServiceProvider);
    final command = launcher is DesktopEmulatorLauncher
        ? await launcher.resolveCommand(widget.emulator)
        : null;
    ref.invalidate(emulatorInstallStatusProvider);
    if (!mounted) return;
    setState(() {
      _chosen = chosen == null || chosen.isEmpty ? null : chosen;
      _launches = command?.toString();
      _loaded = true;
    });
  }

  Future<void> _choose() async {
    final path = await widget.pickFile();
    if (path == null || path.isEmpty) return;
    await ref.read(databaseProvider).setSetting(_settingKey, path);
    await _refresh();
  }

  Future<void> _useAutomatic() async {
    await ref.read(databaseProvider).deleteSetting(_settingKey);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final emulator = widget.emulator;
    final launcher = ref.read(launcherServiceProvider);
    final hasDownload =
        emulator.specFor(launcher.platformKey)?.downloadUrl != null;
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Colors.white60);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
            Navigator.maybePop(context),
      },
      child: SimpleDialog(
        title: Text(emulator.displayName),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: !_loaded
                ? const LinearProgressIndicator()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _chosen == null
                            ? 'Program: automatic detection'
                            : 'Program: $_chosen',
                        style: muted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _launches == null
                            ? 'Not found. Choose the program to use.'
                            : 'Launches: $_launches',
                        style: TextStyle(
                          color: _launches == null
                              ? Colors.amberAccent
                              : Colors.greenAccent,
                        ),
                      ),
                    ],
                  ),
          ),
          SimpleDialogOption(
            onPressed: _choose,
            child: const Text('Choose program…'),
          ),
          if (_chosen != null)
            SimpleDialogOption(
              onPressed: _useAutomatic,
              child: const Text('Use automatic detection'),
            ),
          if (hasDownload)
            SimpleDialogOption(
              onPressed: () => launcher.openInstallPage(emulator),
              child: const Text('Download page'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
