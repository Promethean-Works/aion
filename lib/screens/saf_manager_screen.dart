import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/saf_storage_service.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class SafManagerScreen extends ConsumerStatefulWidget {
  const SafManagerScreen({super.key});
  @override
  ConsumerState<SafManagerScreen> createState() => _SafManagerScreenState();
}

class _SafManagerScreenState extends ConsumerState<SafManagerScreen> {
  String? _treeUri;
  String? _treeName;
  List<SafRomEntry> _entries = const [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(databaseProvider).getSetting('saf_tree_uri').then((v) {
      if (v != null && mounted) {
        setState(() => _treeUri = v);
        _scan();
      }
    });
  }

  Future<void> _pick() async {
    try {
      final dir = await ref.read(safStorageServiceProvider).pickSafRomTree();
      if (dir == null) return;
      await ref.read(databaseProvider).setSetting('saf_tree_uri', dir.uri);
      setState(() {
        _treeUri = dir.uri;
        _treeName = dir.name;
      });
      await _scan();
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  Future<void> _scan() async {
    final uri = _treeUri;
    if (uri == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final systems = await ref.read(systemsConfigProvider.future);
      final exts = {for (final s in systems) ...s.supportedExtensions}.toList();
      final result = await ref
          .read(safStorageServiceProvider)
          .scanSafTree(treeUri: uri, supportedExtensions: exts);
      if (mounted) setState(() => _entries = result);
    } catch (e) {
      if (mounted) setState(() => _error = 'Scan failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return AionScaffold(
      title: 'Scoped Storage & SAF Manager',
      extraBindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonY): _scan,
      },
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Pick SAF Folder'),
        LegendPrompt(buttonLabel: 'Y', actionLabel: 'Rescan Tree'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ListView(
                children: [
                  const SectionLabel('Access granted (SAF)'),
                  GamepadFocusCard(
                    autofocus: true,
                    accentColor: accent,
                    onActivate: _pick,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      color: const Color(0xFF123047),
                      child: Row(
                        children: [
                          const Icon(Icons.folder, size: 40),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Grant SAF Tree Access (content://)',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _treeName ?? _treeUri ?? 'No folder selected',
                                  style: TextStyle(color: accent),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_treeUri != null) ...[
                                  const SizedBox(height: 8),
                                  const StatusChip(
                                    'Persistable Read Granted',
                                    Colors.white70,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.aion.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _error ??
                          'Select the root directory to persist storage access for emulation. '
                              'Use this on Android 13+ or SD cards where All Files Access is unavailable.',
                      style: TextStyle(
                        color: _error == null
                            ? Colors.white70
                            : Colors.redAccent,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: ListView(
                children: [
                  SectionLabel('Scanned SAF content (${_entries.length})'),
                  if (_busy) const LinearProgressIndicator(),
                  for (final e in _entries)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.aion.card,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.insert_drive_file_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              e.fileName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17),
                            ),
                          ),
                          const StatusChip('URI READY', Colors.greenAccent),
                        ],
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
