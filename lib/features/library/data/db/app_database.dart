import 'package:drift/drift.dart';

part 'app_database.g.dart';

class Games extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get systemId => text()();
  TextColumn get rootUri => text()();
  TextColumn get contentUri => text().unique()();
  TextColumn get path => text().nullable()();
  TextColumn get relativePath => text()();
  TextColumn get title => text()();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(tables: [Games])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
