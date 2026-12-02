import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:path/path.dart' as p;

import 'gamepad_focus_card.dart';

/// Gamepad-friendly local folder browser. Roots are internal storage and any
/// mounted SD card / USB volume under /storage. Returns the chosen path or null.
Future<String?> showFolderBrowser(
  BuildContext context, {
  required String title,
  String? start,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _FolderBrowser(title: title, start: start),
  );
}

class _FolderBrowser extends StatefulWidget {
  final String title;
  final String? start;
  const _FolderBrowser({required this.title, this.start});
  @override
  State<_FolderBrowser> createState() => _FolderBrowserState();
}

class _FolderBrowserState extends State<_FolderBrowser> {
  String? _current; // null = list of storage volumes
  List<_Entry> _entries = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.start;
    _open(s != null && Directory(s).existsSync() ? s : null);
  }

  static List<String> _volumes() {
    final out = <String>[];
    if (Directory('/storage/emulated/0').existsSync())
      out.add('/storage/emulated/0');
    try {
      for (final e in Directory('/storage').listSync()) {
        final name = p.basename(e.path);
        if (e is Directory && name != 'emulated' && name != 'self')
          out.add(e.path);
      }
    } catch (_) {}
    return out;
  }

  void _open(String? path) {
    final entries = <_Entry>[];
    String? error;
    if (path == null) {
      for (final v in _volumes()) {
        entries.add(
          _Entry(
            v,
            v == '/storage/emulated/0'
                ? 'Internal storage'
                : 'SD card / USB (${p.basename(v)})',
          ),
        );
      }
    } else {
      try {
        final dirs =
            Directory(path)
                .listSync(followLinks: false)
                .whereType<Directory>()
                .where((d) => !p.basename(d.path).startsWith('.'))
                .toList()
              ..sort(
                (a, b) => p
                    .basename(a.path)
                    .toLowerCase()
                    .compareTo(p.basename(b.path).toLowerCase()),
              );
        for (final d in dirs) {
          entries.add(_Entry(d.path, p.basename(d.path)));
        }
      } catch (e) {
        error = 'Cannot read this folder. Is All Files Access granted?';
      }
    }
    setState(() {
      _current = path;
      _entries = entries;
      _error = error;
    });
  }

  void _up() {
    final c = _current;
    if (c == null) return;
    final isRoot = _volumes().contains(c);
    _open(isRoot ? null : p.dirname(c));
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
            _current == null ? Navigator.pop(context) : _up(),
        const SingleActivator(LogicalKeyboardKey.gameButtonY): () {
          if (_current != null) Navigator.pop(context, _current);
        },
      },
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 620,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _current ?? 'Storage volumes',
                style: const TextStyle(color: Colors.white54),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.amberAccent),
                ),
              Expanded(
                child: _entries.isEmpty && _error == null
                    ? const Center(
                        child: Text(
                          'No subfolders',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _entries.length + (_current == null ? 0 : 1),
                        itemBuilder: (_, i) {
                          if (_current != null && i == 0) {
                            return _row(
                              Icons.arrow_upward,
                              '.. (up)',
                              _up,
                              autofocus: true,
                            );
                          }
                          final e = _entries[i - (_current == null ? 0 : 1)];
                          return _row(
                            _current == null ? Icons.sd_storage : Icons.folder,
                            e.label,
                            () => _open(e.path),
                            autofocus: i == 0,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Text(
              'A open   Y select this folder   B up/close',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.black,
            ),
            onPressed: _current == null
                ? null
                : () => Navigator.pop(context, _current),
            child: const Text('Select this folder'),
          ),
        ],
      ),
    );
  }

  Widget _row(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool autofocus = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: GamepadFocusCard(
      autofocus: autofocus,
      borderRadius: BorderRadius.circular(10),
      onActivate: onTap,
      child: ListTile(dense: true, leading: Icon(icon), title: Text(label)),
    ),
  );
}

class _Entry {
  final String path;
  final String label;
  const _Entry(this.path, this.label);
}
