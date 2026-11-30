import 'saf_platform.dart';

/// Test double: a map of tree URI to relative file paths.
class FakeSafPlatform implements SafPlatform {
  FakeSafPlatform(this.trees);

  final Map<String, List<String>> trees;
  String? nextPick;

  @override
  Future<String?> pickFolder() async => nextPick;

  @override
  Future<List<String>> grantedFolders() async => trees.keys.toList();

  @override
  Future<List<SafFile>> listFiles(String treeUri) async => [
    for (final p in trees[treeUri] ?? const <String>[])
      SafFile(uri: '$treeUri/document/$p', relativePath: p),
  ];
}
