import 'catalogue_exception.dart';
import 'emulator_entry.dart';
import 'json_reader.dart';
import 'system.dart';

/// The parsed, validated systems/emulators catalogue.
class Catalogue {
  Catalogue._(this.systems, this.emulators);

  /// Parses and validates [json]. Throws [CatalogueFormatException] on the
  /// first problem: bad type, duplicate id, or an unknown emulator reference.
  factory Catalogue.fromJson(Object? json) {
    final root = JsonReader('catalogue', json);

    final emulators = <String, EmulatorEntry>{};
    for (final r in root.objectList('emulators')) {
      final entry = EmulatorEntry.fromJson(r);
      if (emulators.containsKey(entry.id)) {
        throw CatalogueFormatException(r.path, 'duplicate id "${entry.id}"');
      }
      emulators[entry.id] = entry;
    }

    final systems = <String, System>{};
    for (final r in root.objectList('systems')) {
      final system = System.fromJson(r);
      if (systems.containsKey(system.id)) {
        throw CatalogueFormatException(r.path, 'duplicate id "${system.id}"');
      }
      for (final (i, ref) in system.emulatorIds.indexed) {
        if (!emulators.containsKey(ref)) {
          throw CatalogueFormatException(
            '${r.path}.emulators[$i]',
            'unknown emulator "$ref"',
          );
        }
      }
      systems[system.id] = system;
    }

    return Catalogue._(
      List.unmodifiable(systems.values),
      Map.unmodifiable(emulators),
    );
  }

  final List<System> systems;
  final Map<String, EmulatorEntry> emulators;

  /// Emulators for [system], in preference order.
  List<EmulatorEntry> emulatorsFor(System system) => [
    for (final id in system.emulatorIds) emulators[id]!,
  ];
}
