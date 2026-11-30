import '../../../core/platform/storage/saf_platform.dart';
import '../domain/scanner.dart';
import 'library_repository.dart';

/// Scans a granted folder and stores what it finds. Returns the number of
/// games found under it.
class LibraryScanService {
  LibraryScanService({
    required this.saf,
    required this.scanner,
    required this.repository,
  });

  final SafPlatform saf;
  final LibraryScanner scanner;
  final LibraryRepository repository;

  Future<int> scan(String treeUri) async {
    final files = await saf.listFiles(treeUri);
    final games = scanner.scan(treeUri, files);
    await repository.applyScan(treeUri, games);
    return games.length;
  }
}
