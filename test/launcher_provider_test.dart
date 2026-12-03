import 'dart:io';

import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/platform/desktop_emulator_launcher.dart';
import 'package:aion_launcher/providers/app_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Directory tmp;

  setUp(() {
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    tmp = Directory.systemTemp.createTempSync('aion_launcher_provider');
  });
  tearDown(() async {
    container.dispose();
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  // The test host is never Android, so the provider must pick desktop.
  test('desktop hosts get the desktop launcher', () {
    final launcher = container.read(launcherServiceProvider);
    expect(launcher, isA<DesktopEmulatorLauncher>());
    expect(launcher.platformKey, isNot('android'));
  });

  test('the executable chosen in settings is used for lookup', () async {
    final exe = File('${tmp.path}/my-emulator')..writeAsStringSync('');
    final launcher =
        container.read(launcherServiceProvider) as DesktopEmulatorLauncher;
    final profile = EmulatorProfile.fromJson({
      'id': 'custom',
      'displayName': 'Custom',
      'systemIds': ['x'],
      'platforms': {
        launcher.platformKey: {'executable': 'definitely-not-installed-xyz'},
      },
    });

    expect(await launcher.resolveCommand(profile), isNull);

    await db.setSetting(emulatorExecutableSettingKey('custom'), exe.path);
    final command = await launcher.resolveCommand(profile);

    expect(command?.executable, exe.path);
  });
}
