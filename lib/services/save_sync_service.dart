import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class SaveSyncTarget {
  final String label;
  final String directoryPath;
  const SaveSyncTarget({required this.label, required this.directoryPath});
}

class SaveSyncService {
  static const List<SaveSyncTarget> defaultTargets = [
    SaveSyncTarget(
      label: 'RetroArch Saves & States',
      directoryPath: '/storage/emulated/0/RetroArch/saves',
    ),
    SaveSyncTarget(
      label: 'PPSSPP SaveData',
      directoryPath: '/storage/emulated/0/PSP/SAVEDATA',
    ),
    SaveSyncTarget(
      label: 'Dolphin GameCube/Wii Saves',
      directoryPath: '/storage/emulated/0/dolphin-emu/GC',
    ),
  ];

  Future<String> pushSaveBundleToWebDav({
    required SaveSyncTarget target,
    required String webDavBaseUrl,
    required String username,
    required String password,
  }) async {
    final sourceDir = Directory(target.directoryPath);
    if (!await sourceDir.exists()) {
      throw Exception('Save directory not found: ${target.directoryPath}');
    }

    final tempDir = await getTemporaryDirectory();
    final safeName = target.label.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '_',
    );
    final zipPath = p.join(tempDir.path, 'aion_save_$safeName.zip');

    await ZipFileEncoder().zipDirectory(sourceDir, filename: zipPath);
    final bytes = await File(zipPath).readAsBytes();

    final cleanBase = webDavBaseUrl.endsWith('/')
        ? webDavBaseUrl.substring(0, webDavBaseUrl.length - 1)
        : webDavBaseUrl;
    final uploadUri = Uri.parse('$cleanBase/aion_save_$safeName.zip');
    final basicAuth =
        'Basic ${base64Encode(utf8.encode('$username:$password'))}';

    final response = await http.put(
      uploadUri,
      headers: {'Authorization': basicAuth, 'Content-Type': 'application/zip'},
      body: bytes,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'WebDAV upload failed (${response.statusCode}): ${response.body}',
      );
    }
    return 'Synced ${target.label} (${(bytes.length / 1024).toStringAsFixed(1)} KB)';
  }
}
