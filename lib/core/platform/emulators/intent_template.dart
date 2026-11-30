import '../../../features/library/domain/emulator_entry.dart';
import 'game_ref.dart';
import 'intent_spec.dart';

/// Thrown when an entry's `launch` template cannot be rendered for a game.
class LaunchTemplateException implements Exception {
  const LaunchTemplateException(this.message);
  final String message;
  @override
  String toString() => 'LaunchTemplateException: $message';
}

/// Renders an [EmulatorEntry.launch] template into an [IntentSpec].
///
/// Template keys: `action`, `component`, `data`, `mimeType`, `extras` (map of
/// string to string), and `package` (a bool; when true the intent is pinned to
/// the installed package). String values may use `{path}`, `{uri}`,
/// `{fileName}`, `{package}` and any key in [extraVars]. An unknown
/// placeholder, or `{uri}` for a game without a content URI, throws.
IntentSpec renderIntent(
  EmulatorEntry entry, {
  required String installedPackage,
  required GameRef game,
  Map<String, String> extraVars = const {},
}) {
  final vars = {
    'path': game.path,
    'fileName': game.path.split('/').last,
    'package': installedPackage,
    ...extraVars,
    if (game.contentUri != null) 'uri': game.contentUri!,
  };

  String? str(String key) {
    final v = entry.launch[key];
    if (v == null) return null;
    if (v is! String) {
      throw LaunchTemplateException('${entry.id}: "$key" must be a string');
    }
    return _fill(entry.id, v, vars);
  }

  final rawExtras = entry.launch['extras'];
  if (rawExtras != null && rawExtras is! Map<String, Object?>) {
    throw LaunchTemplateException('${entry.id}: "extras" must be an object');
  }
  final extras = <String, String>{};
  for (final e in (rawExtras as Map<String, Object?>? ?? {}).entries) {
    final v = e.value;
    if (v is! String) {
      throw LaunchTemplateException(
        '${entry.id}: extras.${e.key} must be a string',
      );
    }
    extras[e.key] = _fill(entry.id, v, vars);
  }

  return IntentSpec(
    action: str('action'),
    component: str('component'),
    data: str('data'),
    mimeType: str('mimeType'),
    package: entry.launch['package'] == true ? installedPackage : null,
    extras: extras,
  );
}

final _placeholder = RegExp(r'\{(\w+)\}');

String _fill(String id, String template, Map<String, String> vars) {
  return template.replaceAllMapped(_placeholder, (m) {
    final value = vars[m[1]];
    if (value == null) {
      throw LaunchTemplateException(
        m[1] == 'uri'
            ? '$id: game has no content URI'
            : '$id: unknown placeholder {${m[1]}}',
      );
    }
    return value;
  });
}
