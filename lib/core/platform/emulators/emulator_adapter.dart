import 'package:flutter/services.dart' show PlatformException;

import '../../../features/library/domain/emulator_entry.dart';
import 'emulator_platform.dart';
import 'game_ref.dart';
import 'install_state.dart';
import 'intent_template.dart';
import 'launch_result.dart';

/// Detects and launches one kind of emulator.
abstract interface class EmulatorAdapter {
  Future<InstallState> detect(EmulatorEntry entry);
  Future<LaunchResult> launch(EmulatorEntry entry, GameRef game);
}

/// Shared detection and launch plumbing. Installed when any of the entry's
/// package names is installed; subclasses decide how the intent is built.
abstract class PackageEmulatorAdapter implements EmulatorAdapter {
  const PackageEmulatorAdapter(this.platform);

  final EmulatorPlatform platform;

  Future<String?> installedPackage(EmulatorEntry entry) async {
    for (final name in entry.packageNames) {
      if (await platform.isPackageInstalled(name)) return name;
    }
    return null;
  }

  @override
  Future<InstallState> detect(EmulatorEntry entry) async =>
      await installedPackage(entry) == null
      ? InstallState.notInstalled
      : InstallState.installed;

  /// Extra template variables for [game]; may throw [LaunchTemplateException].
  Map<String, String> variablesFor(
    EmulatorEntry entry,
    GameRef game,
    String package,
  ) => const {};

  @override
  Future<LaunchResult> launch(EmulatorEntry entry, GameRef game) async {
    final package = await installedPackage(entry);
    if (package == null) return const LaunchNotInstalled();
    try {
      final intent = renderIntent(
        entry,
        installedPackage: package,
        game: game,
        extraVars: variablesFor(entry, game, package),
      );
      await platform.startIntent(intent);
      return const Launched();
    } on LaunchTemplateException catch (e) {
      return LaunchFailed(e.message);
    } on PlatformException catch (e) {
      return LaunchFailed(e.message ?? e.code);
    }
  }
}

/// Launches an emulator purely from its catalogue `launch` template.
class StandaloneAdapter extends PackageEmulatorAdapter {
  const StandaloneAdapter(super.platform);
}

/// RetroArch: the template plus a per-system core, from `launch.cores`
/// (system id to core file name). Exposes `{core}` and `{corePath}`.
/// RetroArch needs a real file path for the game (`{path}`).
class RetroArchAdapter extends PackageEmulatorAdapter {
  const RetroArchAdapter(super.platform);

  @override
  Map<String, String> variablesFor(
    EmulatorEntry entry,
    GameRef game,
    String package,
  ) {
    final cores = entry.launch['cores'];
    final core = cores is Map<String, Object?> ? cores[game.systemId] : null;
    if (core is! String) {
      throw LaunchTemplateException(
        '${entry.id}: no core configured for system "${game.systemId}"',
      );
    }
    return {'core': core, 'corePath': '/data/data/$package/cores/$core'};
  }
}

/// Dispatches by [EmulatorEntry.kind]. Kinds without an adapter yet report
/// [LaunchFailed] and are never detected as installed.
class KindEmulatorAdapter implements EmulatorAdapter {
  const KindEmulatorAdapter(this._adapters);

  final Map<EmulatorKind, EmulatorAdapter> _adapters;

  @override
  Future<InstallState> detect(EmulatorEntry entry) async =>
      await _adapters[entry.kind]?.detect(entry) ?? InstallState.notInstalled;

  @override
  Future<LaunchResult> launch(EmulatorEntry entry, GameRef game) async =>
      await _adapters[entry.kind]?.launch(entry, game) ??
      LaunchFailed('${entry.id}: no adapter for kind ${entry.kind.name}');
}
