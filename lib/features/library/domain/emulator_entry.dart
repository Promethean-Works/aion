import 'json_reader.dart';

enum EmulatorKind {
  retroarchCore,
  standalone,
  pcCompat,
  streaming,
  nativeAndroid,
}

enum EmulatorStatus { stable, experimental, discontinued, unavailable }

/// One emulator (or launch mechanism) the catalogue knows about.
///
/// [launch] is an opaque template interpreted by the adapter for [kind];
/// adding an entry for an existing kind needs no Dart changes.
class EmulatorEntry {
  const EmulatorEntry({
    required this.id,
    required this.name,
    required this.kind,
    required this.packageNames,
    required this.launch,
    required this.status,
    this.homepage,
    this.notes,
  });

  factory EmulatorEntry.fromJson(JsonReader r) {
    return EmulatorEntry(
      id: r.string('id'),
      name: r.string('name'),
      kind: r.enumValue('kind', EmulatorKind.values),
      packageNames: r.stringList('packageNames'),
      launch: r.object('launch'),
      status: r.enumValue('status', EmulatorStatus.values),
      homepage: r.optionalString('homepage'),
      notes: r.optionalString('notes'),
    );
  }

  final String id;
  final String name;
  final EmulatorKind kind;
  final List<String> packageNames;
  final Map<String, Object?> launch;
  final EmulatorStatus status;
  final String? homepage;
  final String? notes;
}
