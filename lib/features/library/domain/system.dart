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
    this.folders = const [],
  });

  factory System.fromJson(JsonReader r) {
    return System(
      id: r.string('id'),
      name: r.string('name'),
      manufacturer: r.string('manufacturer'),
      group: r.enumValue('group', SystemGroup.values),
      extensions: [for (final e in r.stringList('extensions')) e.toLowerCase()],
      emulatorIds: r.stringList('emulators', allowEmpty: true),
      folders: [
        for (final f in r.optionalStringList('folders') ?? const <String>[])
          f.toLowerCase(),
      ],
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

  /// Extra folder names (lower case) that hint a file belongs to this system,
  /// besides [id]. Used to resolve ambiguous extensions.
  final List<String> folders;
}
