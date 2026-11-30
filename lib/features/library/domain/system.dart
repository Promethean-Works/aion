import 'json_reader.dart';

enum SystemGroup { nintendo, sony, sega, arcade, computer, other }

/// A game system. Listed even when no emulator for it is installed.
class System {
  const System({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.group,
    required this.extensions,
    required this.emulatorIds,
  });

  factory System.fromJson(JsonReader r) {
    return System(
      id: r.string('id'),
      name: r.string('name'),
      manufacturer: r.string('manufacturer'),
      group: r.enumValue('group', SystemGroup.values),
      extensions: [for (final e in r.stringList('extensions')) e.toLowerCase()],
      emulatorIds: r.stringList('emulators', allowEmpty: true),
    );
  }

  final String id;
  final String name;
  final String manufacturer;
  final SystemGroup group;

  /// Lower-case file extensions without the dot, e.g. `nes`.
  final List<String> extensions;

  /// Ordered references to [EmulatorEntry.id]; first is the default.
  final List<String> emulatorIds;
}
