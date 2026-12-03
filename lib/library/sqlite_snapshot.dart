import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

/// A read-only view of another program's SQLite file.
abstract interface class SqlSnapshot {
  /// Runs a `SELECT` (or `PRAGMA table_info`) and returns the rows.
  Future<List<Map<String, Object?>>> select(String sql);

  /// Releases the snapshot and deletes its temporary copy.
  Future<void> close();
}

typedef SnapshotOpener = Future<SqlSnapshot> Function(String databasePath);

/// Opens a snapshot of [databasePath] without touching the original.
///
/// Programs such as the itch app keep their database open in WAL mode, so
/// the file is copied (with its `-wal` and `-shm` side files) into a temporary
/// folder and the copy is opened. Aion never writes to the original.
Future<SqlSnapshot> openSqliteSnapshot(String databasePath) async {
  final tmp = await Directory.systemTemp.createTemp('aion_snapshot');
  try {
    final copy = p.join(tmp.path, 'db.sqlite');
    await File(databasePath).copy(copy);
    for (final suffix in const ['-wal', '-shm']) {
      final side = File('$databasePath$suffix');
      if (await side.exists()) await side.copy('$copy$suffix');
    }
    final executor = NativeDatabase(File(copy));
    await executor.ensureOpen(_NoMigrations());
    return _DriftSnapshot(executor, tmp);
  } catch (_) {
    await tmp.delete(recursive: true);
    rethrow;
  }
}

/// Opening the copy must not run any migration of ours.
class _NoMigrations implements QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

class _DriftSnapshot implements SqlSnapshot {
  _DriftSnapshot(this._executor, this._dir);
  final QueryExecutor _executor;
  final Directory _dir;

  @override
  Future<List<Map<String, Object?>>> select(String sql) =>
      _executor.runSelect(sql, const []);

  @override
  Future<void> close() async {
    await _executor.close();
    await _dir.delete(recursive: true);
  }
}
