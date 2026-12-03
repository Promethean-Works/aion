import 'package:material_ui/material_ui.dart';

import '../platform/launch_spec.dart';

Color _parseColor(String hex) {
  final h = hex.replaceFirst('#', '');
  return Color(int.parse(h.length == 6 ? 'FF$h' : h, radix: 16));
}

class SystemConfig {
  final String id;
  final String name;
  final String shortName;
  final List<String> folderNames;
  final Color accentColor;
  final List<String> supportedExtensions;
  final String defaultEmulatorId;

  /// ScreenScraper `systemeid`, used for metadata lookups.
  final int? screenscraperId;

  /// A store tab (Steam, Epic, GOG) filled by a library source, not by
  /// scanning ROM folders. Has no emulator and no folder mapping.
  final bool isStore;

  const SystemConfig({
    required this.id,
    required this.name,
    required this.shortName,
    required this.folderNames,
    required this.accentColor,
    required this.supportedExtensions,
    required this.defaultEmulatorId,
    this.screenscraperId,
    this.isStore = false,
  });

  factory SystemConfig.fromJson(Map<String, dynamic> j) => SystemConfig(
    id: j['id'] as String,
    name: j['name'] as String,
    shortName: j['shortName'] as String,
    folderNames: List<String>.from(j['folderNames'] as List),
    accentColor: _parseColor(j['accentColor'] as String),
    supportedExtensions: List<String>.from(j['supportedExtensions'] as List),
    defaultEmulatorId: j['defaultEmulatorId'] as String,
    screenscraperId: j['screenscraperId'] as int?,
  );
}

/// Tabs for store libraries. Not in `systems.json` because they are not
/// emulated systems; `systemsConfigProvider` appends them.
const storeSystems = [
  SystemConfig(
    id: 'steam',
    name: 'Steam',
    shortName: 'Steam',
    folderNames: [],
    accentColor: Color(0xFF1B9AF7),
    supportedExtensions: [],
    defaultEmulatorId: '',
    isStore: true,
  ),
  SystemConfig(
    id: 'epic',
    name: 'Epic Games',
    shortName: 'Epic',
    folderNames: [],
    accentColor: Color(0xFF9CA3AF),
    supportedExtensions: [],
    defaultEmulatorId: '',
    isStore: true,
  ),
  SystemConfig(
    id: 'gog',
    name: 'GOG',
    shortName: 'GOG',
    folderNames: [],
    accentColor: Color(0xFFA855F7),
    supportedExtensions: [],
    defaultEmulatorId: '',
    isStore: true,
  ),
  SystemConfig(
    id: 'itch',
    name: 'itch.io',
    shortName: 'itch',
    folderNames: [],
    accentColor: Color(0xFFFA5C5C),
    supportedExtensions: [],
    defaultEmulatorId: '',
    isStore: true,
  ),
  SystemConfig(
    id: 'heroic',
    name: 'Heroic',
    shortName: 'Heroic',
    folderNames: [],
    accentColor: Color(0xFF38BDF8),
    supportedExtensions: [],
    defaultEmulatorId: '',
    isStore: true,
  ),
];

class EmulatorProfile {
  final String id;
  final String displayName;
  final List<String> systemIds;

  /// True when the emulator/core opens `.zip` ROMs itself, so Aion passes the
  /// archive through instead of extracting it first.
  final bool readsZip;

  /// How to start this emulator, keyed by platform (`android`, `windows`,
  /// `linux`, `macos`). A platform missing here is unsupported for this
  /// profile.
  final Map<String, LaunchSpec> launch;

  const EmulatorProfile({
    required this.id,
    required this.displayName,
    required this.systemIds,
    required this.launch,
    this.readsZip = false,
  });

  factory EmulatorProfile.fromJson(Map<String, dynamic> j) => EmulatorProfile(
    id: j['id'] as String,
    displayName: j['displayName'] as String,
    systemIds: List<String>.from(j['systemIds'] as List),
    readsZip: j['readsZip'] as bool? ?? false,
    launch: parseLaunchSpecs(j),
  );

  /// Launch details for [platformKey], or null if unsupported there.
  LaunchSpec? specFor(String platformKey) => launch[platformKey];

  bool isAvailableOn(String platformKey) => launch.containsKey(platformKey);

  /// The Android intent spec, if this profile supports Android.
  AndroidLaunchSpec? get android {
    final spec = launch['android'];
    return spec is AndroidLaunchSpec ? spec : null;
  }
}
