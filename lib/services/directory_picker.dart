import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/folder_browser.dart';

/// On desktop the operating system's folder dialog is used. On Android:
///
/// Picks a directory with AION's own browser, which only lists real device storage
/// (internal storage and SD cards). The system SAF picker is deliberately not used
/// because it also offers cloud providers such as Google Drive, whose files can't be
/// scanned or launched.
Future<DirectoryPick> pickDirectoryPath(
  BuildContext context, {
  String? dialogTitle,
}) async {
  if (!Platform.isAndroid) {
    try {
      final uri = await FilePicker.pickDirectory(dialogTitle: dialogTitle);
      return uri == null
          ? const DirectoryPick.cancelled()
          : DirectoryPick.ok(uri.toFilePath());
    } catch (e) {
      return DirectoryPick.failed('$e');
    }
  }
  final path = await showFolderBrowser(
    context,
    title: dialogTitle ?? 'Select folder',
  );
  return path == null
      ? const DirectoryPick.cancelled()
      : DirectoryPick.ok(path);
}

class DirectoryPick {
  final String? path;
  final String? error;
  final bool isCancelled;
  const DirectoryPick.ok(String this.path) : error = null, isCancelled = false;
  const DirectoryPick.failed(String this.error)
    : path = null,
      isCancelled = false;
  const DirectoryPick.cancelled()
    : path = null,
      error = null,
      isCancelled = true;
}
