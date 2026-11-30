import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/platform/storage/method_channel_saf_platform.dart';
import '../../../core/platform/storage/saf_platform.dart';
import '../domain/catalogue.dart';
import '../domain/scanner.dart';
import 'catalogue_loader.dart';
import 'db/app_database.dart';
import 'library_repository.dart';
import 'library_scan_service.dart';

final safPlatformProvider = Provider<SafPlatform>(
  (ref) => MethodChannelSafPlatform(),
);

final catalogueProvider = FutureProvider<Catalogue>((ref) => loadCatalogue());

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(
    LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(
        File(p.join(dir.path, 'aion.sqlite')),
      );
    }),
  );
  ref.onDispose(db.close);
  return db;
});

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => LibraryRepository(ref.watch(databaseProvider)),
);

final libraryScanServiceProvider = FutureProvider<LibraryScanService>((
  ref,
) async {
  final catalogue = await ref.watch(catalogueProvider.future);
  return LibraryScanService(
    saf: ref.watch(safPlatformProvider),
    scanner: LibraryScanner(catalogue),
    repository: ref.watch(libraryRepositoryProvider),
  );
});
