import 'dart:io';

import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/platform/desktop_emulator_launcher.dart';
import 'package:aion_launcher/providers/app_providers.dart';
import 'package:aion_launcher/screens/settings_screen.dart';
import 'package:aion_launcher/widgets/emulator_executable_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_support.dart';

/// Settings kept in a map: the real database does not run under FakeAsync.
class _SettingsDb extends StubDb {
  _SettingsDb() : super(const []);
  final settings = <String, String>{};

  @override
  Future<String?> getSetting(String key) async => settings[key];
  @override
  Future<void> setSetting(String key, String value) async =>
      settings[key] = value;
  @override
  Future<void> deleteSetting(String key) async => settings.remove(key);
}

final _dolphin = EmulatorProfile.fromJson({
  'id': 'dolphin_gc',
  'displayName': 'Dolphin Emulator',
  'systemIds': ['gc'],
  'platforms': {
    'linux': {
      'executable': 'dolphin-emu',
      'downloadUrl': 'https://dolphin-emu.org/download/',
    },
  },
});

void main() {
  setUpAll(loadTestConfig);

  late _SettingsDb db;
  late Set<String> files;
  late List<List<String>> ran;

  DesktopEmulatorLauncher newLauncher() => DesktopEmulatorLauncher(
    platformKey: 'linux',
    environment: const {'PATH': '/usr/bin'},
    fileExists: files.contains,
    run: (exe, args) async {
      ran.add([exe, ...args]);
      return ProcessResult(0, 0, '', '');
    },
    userExecutable: (id) => db.getSetting(emulatorExecutableSettingKey(id)),
  );

  setUp(() {
    db = _SettingsDb();
    files = {};
    ran = [];
  });

  void bigScreen(WidgetTester t) {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  List<Override> overrides() =>
      testOverrides(database: db, launcher: newLauncher());

  Future<void> open(
    WidgetTester tester, {
    Future<String?> Function()? pickFile,
  }) async {
    bigScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEmulatorExecutableDialog(
                context,
                _dolphin,
                pickFile: pickFile,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows that the program was not found', (tester) async {
    await open(tester);
    expect(find.text('Dolphin Emulator'), findsOneWidget);
    expect(find.text('Program: automatic detection'), findsOneWidget);
    expect(find.textContaining('Not found'), findsOneWidget);
    expect(find.text('Use automatic detection'), findsNothing);
  });

  testWidgets('shows the program found by automatic detection', (tester) async {
    files.add('/usr/bin/dolphin-emu');
    await open(tester);
    expect(find.text('Launches: /usr/bin/dolphin-emu'), findsOneWidget);
  });

  testWidgets('choosing a program saves it and shows it', (tester) async {
    files.add('/opt/emus/dolphin');
    await open(tester, pickFile: () async => '/opt/emus/dolphin');

    await tester.tap(find.text('Choose program…'));
    await tester.pumpAndSettle();

    expect(
      db.settings[emulatorExecutableSettingKey('dolphin_gc')],
      '/opt/emus/dolphin',
    );
    expect(find.text('Program: /opt/emus/dolphin'), findsOneWidget);
    expect(find.text('Launches: /opt/emus/dolphin'), findsOneWidget);
    expect(find.text('Use automatic detection'), findsOneWidget);
  });

  testWidgets('a chosen path that no longer exists is reported', (
    tester,
  ) async {
    db.settings[emulatorExecutableSettingKey('dolphin_gc')] = '/gone/dolphin';
    await open(tester);
    expect(find.text('Program: /gone/dolphin'), findsOneWidget);
    expect(find.textContaining('Not found'), findsOneWidget);
  });

  testWidgets('automatic detection clears the choice', (tester) async {
    files.addAll(['/opt/emus/dolphin', '/usr/bin/dolphin-emu']);
    db.settings[emulatorExecutableSettingKey('dolphin_gc')] =
        '/opt/emus/dolphin';
    await open(tester);
    expect(find.text('Launches: /opt/emus/dolphin'), findsOneWidget);

    await tester.tap(find.text('Use automatic detection'));
    await tester.pumpAndSettle();

    expect(db.settings, isEmpty);
    expect(find.text('Program: automatic detection'), findsOneWidget);
    expect(find.text('Launches: /usr/bin/dolphin-emu'), findsOneWidget);
  });

  testWidgets('cancelling the file dialog changes nothing', (tester) async {
    await open(tester, pickFile: () async => null);
    await tester.tap(find.text('Choose program…'));
    await tester.pumpAndSettle();
    expect(db.settings, isEmpty);
    expect(find.text('Program: automatic detection'), findsOneWidget);
  });

  testWidgets('the download page opens through the launcher', (tester) async {
    await open(tester);
    await tester.tap(find.text('Download page'));
    await tester.pumpAndSettle();
    expect(ran.last, ['xdg-open', 'https://dolphin-emu.org/download/']);
  });

  testWidgets('Close dismisses the dialog', (tester) async {
    await open(tester);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Dolphin Emulator'), findsNothing);
  });

  testWidgets('desktop Settings rows open the picker', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // The shared fixture reports most emulators as missing.
    expect(find.text('MISSING · SET'), findsWidgets);
    expect(find.text('INSTALLED'), findsWidgets);
    expect(find.text('MISSING · GET'), findsNothing);
    // The section label is upper-cased and drops the Android-only suffix.
    expect(find.text('CONFIGURED EMULATORS'), findsOneWidget);

    await tester.tap(find.text('RetroArch (mGBA Core)'));
    await tester.pumpAndSettle();
    expect(find.text('Choose program…'), findsOneWidget);
  });
}
