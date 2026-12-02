import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/save_sync_service.dart';
import '../widgets/aion_scaffold.dart';
import '../widgets/controller_legend_bar.dart';
import '../widgets/gamepad_focus_card.dart';

class SaveSyncScreen extends ConsumerStatefulWidget {
  const SaveSyncScreen({super.key});
  @override
  ConsumerState<SaveSyncScreen> createState() => _SaveSyncScreenState();
}

class _SaveSyncScreenState extends ConsumerState<SaveSyncScreen> {
  final _url = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  String _status = 'Configure a WebDAV endpoint to back up emulator saves.';
  bool _syncing = false;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    _url.text = await db.getSetting('webdav_url') ?? '';
    _user.text = await db.getSetting('webdav_user') ?? '';
    _pass.text = await db.getSetting('webdav_pass') ?? '';
  }

  Future<void> _sync(SaveSyncTarget t) async {
    if (_url.text.trim().isEmpty) {
      setState(() => _status = 'Enter a WebDAV server URL first.');
      return;
    }
    setState(() {
      _syncing = true;
      _ok = false;
      _status = 'Zipping & uploading ${t.label}...';
    });
    final db = ref.read(databaseProvider);
    await db.setSetting('webdav_url', _url.text.trim());
    await db.setSetting('webdav_user', _user.text.trim());
    await db.setSetting('webdav_pass', _pass.text);
    try {
      final msg = await ref
          .read(saveSyncServiceProvider)
          .pushSaveBundleToWebDav(
            target: t,
            webDavBaseUrl: _url.text.trim(),
            username: _user.text.trim(),
            password: _pass.text,
          );
      if (mounted) {
        setState(() {
          _status = msg;
          _ok = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Sync error: $e');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    InputDecoration deco(String l, [String? hint]) => InputDecoration(
      labelText: l,
      hintText: hint,
      filled: true,
      fillColor: context.aion.card,
    );

    return AionScaffold(
      title: 'Cloud Save & State Sync',
      legend: const [
        LegendPrompt(buttonLabel: 'A', actionLabel: 'Backup Save Folder'),
        LegendPrompt(buttonLabel: 'B', actionLabel: 'Back'),
      ],
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.aion.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (_ok ? Colors.greenAccent : accent).withValues(
                    alpha: 0.4,
                  ),
                ),
              ),
              child: Row(
                children: [
                  if (_ok)
                    const Icon(Icons.cloud_done, color: Colors.greenAccent),
                  if (_ok) const SizedBox(width: 10),
                  Expanded(
                    child: Text(_status, style: const TextStyle(fontSize: 17)),
                  ),
                ],
              ),
            ),
            if (_syncing)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: SectionLabel('CloudSave & WebDAV settings'),
                          ),
                          TextField(
                            controller: _url,
                            decoration: deco(
                              'WebDAV Server URL',
                              'https://cloud.example.com/remote.php/dav/files/user/Saves',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _user,
                            decoration: deco('Username'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pass,
                            obscureText: true,
                            decoration: deco('App Password / Token'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 6,
                    child: ListView(
                      children: [
                        const SectionLabel('Synced directories'),
                        for (
                          var i = 0;
                          i < SaveSyncService.defaultTargets.length;
                          i++
                        )
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GamepadFocusCard(
                              autofocus: i == 0,
                              accentColor: accent,
                              onActivate: _syncing
                                  ? null
                                  : () => _sync(
                                      SaveSyncService.defaultTargets[i],
                                    ),
                              child: ListTile(
                                leading: Icon(
                                  Icons.cloud_upload_rounded,
                                  color: accent,
                                ),
                                title: Text(
                                  SaveSyncService.defaultTargets[i].label,
                                ),
                                subtitle: Text(
                                  SaveSyncService
                                      .defaultTargets[i]
                                      .directoryPath,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white54,
                                  ),
                                ),
                                trailing: StatusChip('PUSH ZIP', accent),
                              ),
                            ),
                          ),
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
