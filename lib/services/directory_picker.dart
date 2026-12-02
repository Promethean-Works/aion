import 'package:material_ui/material_ui.dart';

import '../widgets/folder_browser.dart';

/// Picks a directory with AION's own browser, which only lists real device storage
/// (internal storage and SD cards). The system SAF picker is deliberately not used
/// because it also offers cloud providers such as Google Drive, whose files can't be
/// scanned or launched.
Future<DirectoryPick> pickDirectoryPath(
  BuildContext context, {
  String? dialogTitle,
}) async {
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
  const DirectoryPick.cancelled()
    : path = null,
      error = null,
      isCancelled = true;
}
