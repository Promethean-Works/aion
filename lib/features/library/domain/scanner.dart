import '../../../core/platform/storage/saf_path.dart';
import '../../../core/platform/storage/saf_platform.dart';
import 'catalogue.dart';
import 'system.dart';

/// A file the scanner assigned to a system.
class ScannedGame {
  const ScannedGame({
    required this.systemId,
    required this.contentUri,
    required this.path,
    required this.relativePath,
    required this.title,
  });

  final String systemId;
  final String contentUri;

  /// Real file path, or null when it can't be derived from the grant.
  final String? path;
  final String relativePath;
  final String title;
}

/// Assigns files to systems by extension. An extension claimed by several
/// systems is resolved by a folder name (a system id or one of its `folders`)
/// anywhere in the relative path; with no such hint the file is skipped.
class LibraryScanner {
  LibraryScanner(Catalogue catalogue) : _bySystem = _index(catalogue.systems);

  final Map<String, List<System>> _bySystem;

  static Map<String, List<System>> _index(List<System> systems) {
    final map = <String, List<System>>{};
    for (final s in systems) {
      for (final e in s.extensions) {
        (map[e] ??= []).add(s);
      }
    }
    return map;
  }

  /// The system for [relativePath], or null if unknown or ambiguous.
  String? classify(String relativePath) {
    final parts = relativePath.split('/');
    final dot = parts.last.lastIndexOf('.');
    if (dot < 0) return null;
    final candidates = _bySystem[parts.last.substring(dot + 1).toLowerCase()];
    if (candidates == null) return null;
    if (candidates.length == 1) return candidates.single.id;

    final folders = {
      for (final p in parts.take(parts.length - 1)) p.toLowerCase(),
    };
    final hinted = [
      for (final s in candidates)
        if (folders.contains(s.id) || s.folders.any(folders.contains)) s,
    ];
    return hinted.length == 1 ? hinted.single.id : null;
  }

  List<ScannedGame> scan(String treeUri, List<SafFile> files) {
    final games = <ScannedGame>[];
    for (final f in files) {
      final systemId = classify(f.relativePath);
      if (systemId == null) continue;
      final name = f.name;
      games.add(
        ScannedGame(
          systemId: systemId,
          contentUri: f.uri,
          path: realPathFor(treeUri, f.relativePath),
          relativePath: f.relativePath,
          title: name.substring(0, name.lastIndexOf('.')),
        ),
      );
    }
    return games;
  }
}
