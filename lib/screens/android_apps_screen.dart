import 'package:material_ui/material_ui.dart';

import '../theme/aion_theme.dart';

import 'package:installed_apps/installed_apps.dart';

import '../widgets/gamepad_focus_card.dart';

/// Grid of launchable Android apps; embedded in the library as the "Android Apps" tab.
class AndroidAppsView extends StatefulWidget {
  final int columns;
  final Color accent;
  const AndroidAppsView({
    super.key,
    this.columns = 5,
    this.accent = const Color(0xFF38BDF8),
  });

  @override
  State<AndroidAppsView> createState() => AndroidAppsViewState();
}

class AndroidAppsViewState extends State<AndroidAppsView> {
  List<AppInfo> _apps = const [];
  bool _loading = true;
  final _focused = ValueNotifier<AppInfo?>(null);

  /// Package of the currently focused app (used by the Y "App Info" binding).
  AppInfo? get focusedApp => _focused.value;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: true,
      excludeNonLaunchableApps: true,
      withIcon: true,
      detectPlatformType: false,
    );
    apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (mounted) {
      setState(() {
        _apps = apps;
        _loading = false;
      });
    }
  }

  void openInfo() {
    final app = focusedApp;
    if (app != null) InstalledApps.openSettings(app.packageName);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_apps.isEmpty) {
      return const Center(
        child: Text(
          'No launchable apps found.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: widget.columns,
        childAspectRatio: 0.95,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _apps.length,
      itemBuilder: (context, i) {
        final app = _apps[i];
        return Focus(
          onFocusChange: (f) {
            if (f) _focused.value = app;
          },
          child: GamepadFocusCard(
            autofocus: i == 0,
            accentColor: widget.accent,
            onActivate: () => InstalledApps.startApp(app.packageName),
            child: Container(
              color: context.aion.cardAlt,
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: app.icon != null
                          ? Image.memory(app.icon!, fit: BoxFit.contain)
                          : const Icon(Icons.android, size: 56),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
