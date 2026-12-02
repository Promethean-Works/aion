import 'dart:async';
import 'dart:io';

import 'package:aion_launcher/theme/aion_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_test/golden_test.dart';
import 'package:material_ui/material_ui.dart';

/// AION is a landscape-only handheld launcher (see lib/main.dart), so goldens
/// render at 1920x1080 instead of a phone preset.
const aionHandheld = Device(
  name: 'aion handheld',
  devicePixelRatio: 1,
  width: 1920,
  height: 1080,
  platform: TargetPlatform.android,
);

/// Landscape phone (about 915x412 dp, like a Pixel 8 Pro rotated).
const aionPhone = Device(
  name: 'aion phone',
  devicePixelRatio: 2,
  width: 915,
  height: 412,
  platform: TargetPlatform.android,
);

/// Landscape 10" tablet (1280x800 dp).
const aionTablet = Device(
  name: 'aion tablet',
  devicePixelRatio: 1.5,
  width: 1280,
  height: 800,
  platform: TargetPlatform.android,
);

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _loadIconFont();
  await _loadHeadingFont();

  goldenTestDefaultDevices = [aionHandheld];
  goldenTestSupportedDevices = [aionHandheld];

  // The app has no localization setup; English only.
  goldenTestSupportedLocales = const [Locale('en')];

  // AION is dark-only: MaterialApp only sets `theme`, built dark by
  // buildAionTheme. Reuse it for both slots and render the dark variant.
  // Add other base themes per test via AionThemes (lib/theme/aion_theme.dart).
  final theme = buildAionTheme();
  goldenTestThemeInTests = theme;
  goldenTestDarkThemeInTests = theme;
  goldenTestSupportedThemes = [Brightness.dark];

  goldenTestSupportedTextScales = const [1.0];

  return testMain();
}

/// Material icons are not loaded under `flutter test`; without this every Icon
/// renders as a blank box. Loaded from the SDK cache, failing open.
Future<void> _loadIconFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (!icons.existsSync()) return;
  try {
    await (FontLoader('MaterialIcons')
          ..addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer))))
        .load();
  } catch (_) {}
}

/// Bundled assets are not registered under `flutter test`; load the shared
/// heading font by hand so goldens show real text instead of boxes.
Future<void> _loadHeadingFont() async {
  final file = File('assets/fonts/LibreBaskerville.ttf');
  if (!file.existsSync()) return;
  await (FontLoader(
    'LibreBaskerville',
  )..addFont(file.readAsBytes().then((b) => ByteData.view(b.buffer)))).load();
}
