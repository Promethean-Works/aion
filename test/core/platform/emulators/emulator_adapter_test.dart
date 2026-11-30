import 'package:aion/core/platform/emulators/emulator_adapter.dart';
import 'package:aion/core/platform/emulators/emulator_providers.dart';
import 'package:aion/core/platform/emulators/fake_emulator_platform.dart';
import 'package:aion/core/platform/emulators/install_state.dart';
import 'package:aion/core/platform/emulators/method_channel_emulator_platform.dart';
import 'package:aion/features/library/domain/emulator_entry.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const entry = EmulatorEntry(
  id: 'retroarch',
  name: 'RetroArch',
  kind: EmulatorKind.retroarchCore,
  packageNames: ['com.retroarch', 'com.retroarch.aarch64'],
  launch: {},
  status: EmulatorStatus.stable,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PackageEmulatorAdapter', () {
    test('installed when the first package is installed', () async {
      final a = PackageEmulatorAdapter(FakeEmulatorPlatform({'com.retroarch'}));
      expect(await a.detect(entry), InstallState.installed);
    });

    test('installed when only a later package is installed', () async {
      final a = PackageEmulatorAdapter(
        FakeEmulatorPlatform({'com.retroarch.aarch64'}),
      );
      expect(await a.detect(entry), InstallState.installed);
    });

    test('not installed when none are installed', () async {
      final a = PackageEmulatorAdapter(FakeEmulatorPlatform({'other.app'}));
      expect(await a.detect(entry), InstallState.notInstalled);
    });
  });

  group('MethodChannelEmulatorPlatform', () {
    const channel = MethodChannel(emulatorChannelName);

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('sends the package name and returns the answer', () async {
      MethodCall? received;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            received = call;
            return true;
          });
      final p = MethodChannelEmulatorPlatform();
      expect(await p.isPackageInstalled('com.retroarch'), isTrue);
      expect(received?.method, 'isPackageInstalled');
      expect(received?.arguments, {'packageName': 'com.retroarch'});
    });

    test('a null answer counts as not installed', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => null);
      expect(
        await MethodChannelEmulatorPlatform().isPackageInstalled('x'),
        isFalse,
      );
    });
  });

  test('the adapter provider uses an overridden platform', () async {
    final container = ProviderContainer(
      overrides: [
        emulatorPlatformProvider.overrideWithValue(
          FakeEmulatorPlatform({'com.retroarch'}),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(
      await container.read(emulatorAdapterProvider).detect(entry),
      InstallState.installed,
    );
  });
}
