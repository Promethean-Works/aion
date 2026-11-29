/// A gaming system (e.g. SNES), like an ES-DE systems entry.
class GameSystem {
  const GameSystem({
    required this.id,
    required this.name,
    required this.fullName,
    this.extensions = const [],
  });

  final String id;
  final String name;
  final String fullName;
  final List<String> extensions;
}

/// A single ROM entry, with scraped metadata filled in later.
class Game {
  const Game({
    required this.systemId,
    required this.path,
    required this.title,
    this.description,
    this.coverPath,
  });

  final String systemId;
  final String path;
  final String title;
  final String? description;
  final String? coverPath;
}
