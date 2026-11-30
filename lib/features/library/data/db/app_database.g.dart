// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GamesTable extends Games with TableInfo<$GamesTable, Game> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _systemIdMeta = const VerificationMeta(
    'systemId',
  );
  @override
  late final GeneratedColumn<String> systemId = GeneratedColumn<String>(
    'system_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rootUriMeta = const VerificationMeta(
    'rootUri',
  );
  @override
  late final GeneratedColumn<String> rootUri = GeneratedColumn<String>(
    'root_uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentUriMeta = const VerificationMeta(
    'contentUri',
  );
  @override
  late final GeneratedColumn<String> contentUri = GeneratedColumn<String>(
    'content_uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _favouriteMeta = const VerificationMeta(
    'favourite',
  );
  @override
  late final GeneratedColumn<bool> favourite = GeneratedColumn<bool>(
    'favourite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favourite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    systemId,
    rootUri,
    contentUri,
    path,
    relativePath,
    title,
    favourite,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'games';
  @override
  VerificationContext validateIntegrity(
    Insertable<Game> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('system_id')) {
      context.handle(
        _systemIdMeta,
        systemId.isAcceptableOrUnknown(data['system_id']!, _systemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_systemIdMeta);
    }
    if (data.containsKey('root_uri')) {
      context.handle(
        _rootUriMeta,
        rootUri.isAcceptableOrUnknown(data['root_uri']!, _rootUriMeta),
      );
    } else if (isInserting) {
      context.missing(_rootUriMeta);
    }
    if (data.containsKey('content_uri')) {
      context.handle(
        _contentUriMeta,
        contentUri.isAcceptableOrUnknown(data['content_uri']!, _contentUriMeta),
      );
    } else if (isInserting) {
      context.missing(_contentUriMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('favourite')) {
      context.handle(
        _favouriteMeta,
        favourite.isAcceptableOrUnknown(data['favourite']!, _favouriteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Game map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Game(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      systemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_id'],
      )!,
      rootUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root_uri'],
      )!,
      contentUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_uri'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      favourite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favourite'],
      )!,
    );
  }

  @override
  $GamesTable createAlias(String alias) {
    return $GamesTable(attachedDatabase, alias);
  }
}

class Game extends DataClass implements Insertable<Game> {
  final int id;
  final String systemId;
  final String rootUri;
  final String contentUri;
  final String? path;
  final String relativePath;
  final String title;
  final bool favourite;
  const Game({
    required this.id,
    required this.systemId,
    required this.rootUri,
    required this.contentUri,
    this.path,
    required this.relativePath,
    required this.title,
    required this.favourite,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['system_id'] = Variable<String>(systemId);
    map['root_uri'] = Variable<String>(rootUri);
    map['content_uri'] = Variable<String>(contentUri);
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    map['relative_path'] = Variable<String>(relativePath);
    map['title'] = Variable<String>(title);
    map['favourite'] = Variable<bool>(favourite);
    return map;
  }

  GamesCompanion toCompanion(bool nullToAbsent) {
    return GamesCompanion(
      id: Value(id),
      systemId: Value(systemId),
      rootUri: Value(rootUri),
      contentUri: Value(contentUri),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      relativePath: Value(relativePath),
      title: Value(title),
      favourite: Value(favourite),
    );
  }

  factory Game.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Game(
      id: serializer.fromJson<int>(json['id']),
      systemId: serializer.fromJson<String>(json['systemId']),
      rootUri: serializer.fromJson<String>(json['rootUri']),
      contentUri: serializer.fromJson<String>(json['contentUri']),
      path: serializer.fromJson<String?>(json['path']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      title: serializer.fromJson<String>(json['title']),
      favourite: serializer.fromJson<bool>(json['favourite']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'systemId': serializer.toJson<String>(systemId),
      'rootUri': serializer.toJson<String>(rootUri),
      'contentUri': serializer.toJson<String>(contentUri),
      'path': serializer.toJson<String?>(path),
      'relativePath': serializer.toJson<String>(relativePath),
      'title': serializer.toJson<String>(title),
      'favourite': serializer.toJson<bool>(favourite),
    };
  }

  Game copyWith({
    int? id,
    String? systemId,
    String? rootUri,
    String? contentUri,
    Value<String?> path = const Value.absent(),
    String? relativePath,
    String? title,
    bool? favourite,
  }) => Game(
    id: id ?? this.id,
    systemId: systemId ?? this.systemId,
    rootUri: rootUri ?? this.rootUri,
    contentUri: contentUri ?? this.contentUri,
    path: path.present ? path.value : this.path,
    relativePath: relativePath ?? this.relativePath,
    title: title ?? this.title,
    favourite: favourite ?? this.favourite,
  );
  Game copyWithCompanion(GamesCompanion data) {
    return Game(
      id: data.id.present ? data.id.value : this.id,
      systemId: data.systemId.present ? data.systemId.value : this.systemId,
      rootUri: data.rootUri.present ? data.rootUri.value : this.rootUri,
      contentUri: data.contentUri.present
          ? data.contentUri.value
          : this.contentUri,
      path: data.path.present ? data.path.value : this.path,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      title: data.title.present ? data.title.value : this.title,
      favourite: data.favourite.present ? data.favourite.value : this.favourite,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Game(')
          ..write('id: $id, ')
          ..write('systemId: $systemId, ')
          ..write('rootUri: $rootUri, ')
          ..write('contentUri: $contentUri, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('title: $title, ')
          ..write('favourite: $favourite')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    systemId,
    rootUri,
    contentUri,
    path,
    relativePath,
    title,
    favourite,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Game &&
          other.id == this.id &&
          other.systemId == this.systemId &&
          other.rootUri == this.rootUri &&
          other.contentUri == this.contentUri &&
          other.path == this.path &&
          other.relativePath == this.relativePath &&
          other.title == this.title &&
          other.favourite == this.favourite);
}

class GamesCompanion extends UpdateCompanion<Game> {
  final Value<int> id;
  final Value<String> systemId;
  final Value<String> rootUri;
  final Value<String> contentUri;
  final Value<String?> path;
  final Value<String> relativePath;
  final Value<String> title;
  final Value<bool> favourite;
  const GamesCompanion({
    this.id = const Value.absent(),
    this.systemId = const Value.absent(),
    this.rootUri = const Value.absent(),
    this.contentUri = const Value.absent(),
    this.path = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.title = const Value.absent(),
    this.favourite = const Value.absent(),
  });
  GamesCompanion.insert({
    this.id = const Value.absent(),
    required String systemId,
    required String rootUri,
    required String contentUri,
    this.path = const Value.absent(),
    required String relativePath,
    required String title,
    this.favourite = const Value.absent(),
  }) : systemId = Value(systemId),
       rootUri = Value(rootUri),
       contentUri = Value(contentUri),
       relativePath = Value(relativePath),
       title = Value(title);
  static Insertable<Game> custom({
    Expression<int>? id,
    Expression<String>? systemId,
    Expression<String>? rootUri,
    Expression<String>? contentUri,
    Expression<String>? path,
    Expression<String>? relativePath,
    Expression<String>? title,
    Expression<bool>? favourite,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (systemId != null) 'system_id': systemId,
      if (rootUri != null) 'root_uri': rootUri,
      if (contentUri != null) 'content_uri': contentUri,
      if (path != null) 'path': path,
      if (relativePath != null) 'relative_path': relativePath,
      if (title != null) 'title': title,
      if (favourite != null) 'favourite': favourite,
    });
  }

  GamesCompanion copyWith({
    Value<int>? id,
    Value<String>? systemId,
    Value<String>? rootUri,
    Value<String>? contentUri,
    Value<String?>? path,
    Value<String>? relativePath,
    Value<String>? title,
    Value<bool>? favourite,
  }) {
    return GamesCompanion(
      id: id ?? this.id,
      systemId: systemId ?? this.systemId,
      rootUri: rootUri ?? this.rootUri,
      contentUri: contentUri ?? this.contentUri,
      path: path ?? this.path,
      relativePath: relativePath ?? this.relativePath,
      title: title ?? this.title,
      favourite: favourite ?? this.favourite,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (systemId.present) {
      map['system_id'] = Variable<String>(systemId.value);
    }
    if (rootUri.present) {
      map['root_uri'] = Variable<String>(rootUri.value);
    }
    if (contentUri.present) {
      map['content_uri'] = Variable<String>(contentUri.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (favourite.present) {
      map['favourite'] = Variable<bool>(favourite.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamesCompanion(')
          ..write('id: $id, ')
          ..write('systemId: $systemId, ')
          ..write('rootUri: $rootUri, ')
          ..write('contentUri: $contentUri, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('title: $title, ')
          ..write('favourite: $favourite')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GamesTable games = $GamesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [games];
}

typedef $$GamesTableCreateCompanionBuilder = GamesCompanion Function({
  Value<int> id,
  required String systemId,
  required String rootUri,
  required String contentUri,
  Value<String?> path,
  required String relativePath,
  required String title,
  Value<bool> favourite,
});
typedef $$GamesTableUpdateCompanionBuilder = GamesCompanion Function({
  Value<int> id,
  Value<String> systemId,
  Value<String> rootUri,
  Value<String> contentUri,
  Value<String?> path,
  Value<String> relativePath,
  Value<String> title,
  Value<bool> favourite,
});

class $$GamesTableFilterComposer extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rootUri => $composableBuilder(
    column: $table.rootUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentUri => $composableBuilder(
    column: $table.contentUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favourite => $composableBuilder(
    column: $table.favourite,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GamesTableOrderingComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rootUri => $composableBuilder(
    column: $table.rootUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentUri => $composableBuilder(
    column: $table.contentUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favourite => $composableBuilder(
    column: $table.favourite,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get systemId =>
      $composableBuilder(column: $table.systemId, builder: (column) => column);

  GeneratedColumn<String> get rootUri =>
      $composableBuilder(column: $table.rootUri, builder: (column) => column);

  GeneratedColumn<String> get contentUri => $composableBuilder(
    column: $table.contentUri,
    builder: (column) => column,
  );

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get favourite =>
      $composableBuilder(column: $table.favourite, builder: (column) => column);
}

class $$GamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamesTable,
          Game,
          $$GamesTableFilterComposer,
          $$GamesTableOrderingComposer,
          $$GamesTableAnnotationComposer,
          $$GamesTableCreateCompanionBuilder,
          $$GamesTableUpdateCompanionBuilder,
          (Game, BaseReferences<_$AppDatabase, $GamesTable, Game>),
          Game,
          PrefetchHooks Function()
        > {
  $$GamesTableTableManager(_$AppDatabase db, $GamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> systemId = const Value.absent(),
                Value<String> rootUri = const Value.absent(),
                Value<String> contentUri = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<bool> favourite = const Value.absent(),
              }) => GamesCompanion(
                id: id,
                systemId: systemId,
                rootUri: rootUri,
                contentUri: contentUri,
                path: path,
                relativePath: relativePath,
                title: title,
                favourite: favourite,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String systemId,
                required String rootUri,
                required String contentUri,
                Value<String?> path = const Value.absent(),
                required String relativePath,
                required String title,
                Value<bool> favourite = const Value.absent(),
              }) => GamesCompanion.insert(
                id: id,
                systemId: systemId,
                rootUri: rootUri,
                contentUri: contentUri,
                path: path,
                relativePath: relativePath,
                title: title,
                favourite: favourite,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GamesTable, Game>(table),
                  BaseReferences<_$AppDatabase, $GamesTable, Game>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamesTable,
      Game,
      $$GamesTableFilterComposer,
      $$GamesTableOrderingComposer,
      $$GamesTableAnnotationComposer,
      $$GamesTableCreateCompanionBuilder,
      $$GamesTableUpdateCompanionBuilder,
      (Game, BaseReferences<_$AppDatabase, $GamesTable, Game>),
      Game,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GamesTableTableManager get games =>
      $$GamesTableTableManager(_db, _db.games);
}
