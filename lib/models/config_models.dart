import 'package:material_ui/material_ui.dart';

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

  const SystemConfig({
    required this.id,
    required this.name,
    required this.shortName,
    required this.folderNames,
    required this.accentColor,
    required this.supportedExtensions,
    required this.defaultEmulatorId,
    this.screenscraperId,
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

class EmulatorProfile {
  final String id;
  final String displayName;
  final List<String> systemIds;
  final String packageName;
  final String intentAction;
  final bool useDataUri;

  /// True when the emulator/core opens `.zip` ROMs itself, so Aion passes the
  /// archive through instead of extracting it first.
  final bool readsZip;

  /// Optional explicit activity class (e.g. `xyz.aethersx2.android.EmulationActivity`).
  final String? activity;
  final Map<String, dynamic> extras;

  /// Optional direct download page for emulators that aren't on Google Play.
  final String? downloadUrl;

  const EmulatorProfile({
    required this.id,
    required this.displayName,
    required this.systemIds,
    required this.packageName,
    required this.intentAction,
    required this.useDataUri,
    this.readsZip = false,
    this.activity,
    this.extras = const {},
    this.downloadUrl,
  });

  factory EmulatorProfile.fromJson(Map<String, dynamic> j) => EmulatorProfile(
    id: j['id'] as String,
    displayName: j['displayName'] as String,
    systemIds: List<String>.from(j['systemIds'] as List),
    packageName: j['packageName'] as String,
    intentAction: j['intentAction'] as String,
    useDataUri: j['useDataUri'] as bool? ?? false,
    readsZip: j['readsZip'] as bool? ?? false,
    activity: j['activity'] as String?,
    extras: Map<String, dynamic>.from(j['extras'] as Map? ?? {}),
    downloadUrl: j['downloadUrl'] as String?,
  );
}
