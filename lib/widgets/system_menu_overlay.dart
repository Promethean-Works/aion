import 'package:android_intent_plus/android_intent.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../screens/achievements_screen.dart';
import '../screens/appearance_screen.dart';
import '../screens/collections_screen.dart';
import '../screens/controller_mapper_screen.dart';
import '../screens/core_bios_manager_screen.dart';
import '../screens/saf_manager_screen.dart';
import '../screens/save_sync_screen.dart';
import '../screens/scraper_screen.dart';
import 'gamepad_focus_card.dart';

/// Quick Power & System overlay triggered by SELECT.
Future<void> showAionSystemMenuOverlay(
  BuildContext context,
  WidgetRef ref,
) async {
  final accent = Theme.of(context).colorScheme.primary;
  final nav = Navigator.of(context);

  Widget item(
    BuildContext ctx,
    IconData icon,
    String label,
    VoidCallback run, {
    bool autofocus = false,
    Color? iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GamepadFocusCard(
        autofocus: autofocus,
        accentColor: accent,
        borderRadius: BorderRadius.circular(12),
        onActivate: () {
          Navigator.pop(ctx);
          run();
        },
        child: ListTile(
          leading: Icon(icon, color: iconColor ?? Colors.white70),
          title: Text(label),
        ),
      ),
    );
  }

  void push(Widget w) => nav.push(MaterialPageRoute(builder: (_) => w));

  await showDialog<void>(
    context: context,
    builder: (ctx) => CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
            Navigator.pop(ctx),
        const SingleActivator(LogicalKeyboardKey.gameButtonSelect): () =>
            Navigator.pop(ctx),
      },
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'System Menu',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 460,
          height: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                item(
                  ctx,
                  Icons.star_rounded,
                  'Favorites & Collections',
                  () => push(const CollectionsScreen()),
                  autofocus: true,
                  iconColor: Colors.amberAccent,
                ),
                item(
                  ctx,
                  Icons.image_search_rounded,
                  'Artwork & Metadata Scraper',
                  () => push(const ScraperScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.gamepad_rounded,
                  'Controller & Hotkey Mapper',
                  () => push(const ControllerMapperScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.memory_rounded,
                  'Core & BIOS Manager',
                  () => push(const CoreBiosManagerScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.emoji_events_rounded,
                  'RetroAchievements',
                  () => push(const AchievementsScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.cloud_upload_rounded,
                  'Cloud Save Sync',
                  () => push(const SaveSyncScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.folder_special_rounded,
                  'Scoped Storage (SAF)',
                  () => push(const SafManagerScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.palette_rounded,
                  'Theme & Appearance',
                  () => push(const AppearanceScreen()),
                  iconColor: accent,
                ),
                item(
                  ctx,
                  Icons.wifi_rounded,
                  'Android Wi-Fi Settings',
                  () => const AndroidIntent(
                    action: 'android.settings.WIFI_SETTINGS',
                  ).launch(),
                ),
                item(
                  ctx,
                  Icons.settings_power_rounded,
                  'Device Settings (power / reboot)',
                  () =>
                      const AndroidIntent(action: 'android.settings.SETTINGS')
                          .launch(),
                ),
                item(
                  ctx,
                  Icons.bluetooth_rounded,
                  'Bluetooth Controllers',
                  () => const AndroidIntent(
                    action: 'android.settings.BLUETOOTH_SETTINGS',
                  ).launch(),
                ),
              ],
            ),
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: Text(
              'A Select   B Close',
              style: TextStyle(color: Colors.white54),
            ),
          ),
        ],
      ),
    ),
  );
}
