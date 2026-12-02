import 'package:path/path.dart' as p;
import 'package:saf_util/saf_util.dart';
import 'package:saf_util/saf_util_platform_interface.dart';

class SafRomEntry {
  final String title;
  final String contentUri;
  final String fileName;
  const SafRomEntry({
    required this.title,
    required this.contentUri,
    required this.fileName,
  });
}

class SafStorageService {
  final SafUtil _safUtil = SafUtil();

  Future<SafDocumentFile?> pickSafRomTree() => _safUtil.pickDirectory(
    writePermission: false,
    persistablePermission: true,
  );

  Future<List<SafRomEntry>> scanSafTree({
    required String treeUri,
    required List<String> supportedExtensions,
  }) async {
    final results = <SafRomEntry>[];
    final files = await _safUtil.list(treeUri);
    for (final doc in files) {
      if (doc.isDir) {
        results.addAll(
          await scanSafTree(
            treeUri: doc.uri,
            supportedExtensions: supportedExtensions,
          ),
        );
        continue;
      }
      final ext = p.extension(doc.name).toLowerCase();
      if (!supportedExtensions.contains(ext)) continue;
      final cleanTitle = p
          .basenameWithoutExtension(doc.name)
          .replaceAll(RegExp(r'\s*[\(\[][^\)\]]*[\)\]]'), '')
          .trim();
      results.add(
        SafRomEntry(
          title: cleanTitle.isEmpty ? doc.name : cleanTitle,
          contentUri: doc.uri,
          fileName: doc.name,
        ),
      );
    }
    return results;
  }
}
