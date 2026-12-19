// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RawEventsTable extends RawEvents
    with TableInfo<$RawEventsTable, RawEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawEventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _queueIdMeta = const VerificationMeta(
    'queueId',
  );
  @override
  late final GeneratedColumn<int> queueId = GeneratedColumn<int>(
    'queue_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _processedMeta = const VerificationMeta(
    'processed',
  );
  @override
  late final GeneratedColumn<bool> processed = GeneratedColumn<bool>(
    'processed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("processed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    queueId,
    source,
    sender,
    packageName,
    body,
    receivedAt,
    processed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('queue_id')) {
      context.handle(
        _queueIdMeta,
        queueId.isAcceptableOrUnknown(data['queue_id']!, _queueIdMeta),
      );
    } else if (isInserting) {
      context.missing(_queueIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(
        _senderMeta,
        sender.isAcceptableOrUnknown(data['sender']!, _senderMeta),
      );
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
        ),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('processed')) {
      context.handle(
        _processedMeta,
        processed.isAcceptableOrUnknown(data['processed']!, _processedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      queueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queue_id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      sender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender'],
      ),
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      ),
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      )!,
      processed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}processed'],
      )!,
    );
  }

  @override
  $RawEventsTable createAlias(String alias) {
    return $RawEventsTable(attachedDatabase, alias);
  }
}

class RawEvent extends DataClass implements Insertable<RawEvent> {
  final int id;

  /// Native queue row id. UNIQUE makes re-importing a replayed row a no-op,
  /// which is what makes at-least-once delivery safe.
  final int queueId;
  final String source;
  final String? sender;
  final String? packageName;
  final String body;
  final int receivedAt;
  final bool processed;
  const RawEvent({
    required this.id,
    required this.queueId,
    required this.source,
    this.sender,
    this.packageName,
    required this.body,
    required this.receivedAt,
    required this.processed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['queue_id'] = Variable<int>(queueId);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || sender != null) {
      map['sender'] = Variable<String>(sender);
    }
    if (!nullToAbsent || packageName != null) {
      map['package_name'] = Variable<String>(packageName);
    }
    map['body'] = Variable<String>(body);
    map['received_at'] = Variable<int>(receivedAt);
    map['processed'] = Variable<bool>(processed);
    return map;
  }

  RawEventsCompanion toCompanion(bool nullToAbsent) {
    return RawEventsCompanion(
      id: Value(id),
      queueId: Value(queueId),
      source: Value(source),
      sender: sender == null && nullToAbsent
          ? const Value.absent()
          : Value(sender),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      body: Value(body),
      receivedAt: Value(receivedAt),
      processed: Value(processed),
    );
  }

  factory RawEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawEvent(
      id: serializer.fromJson<int>(json['id']),
      queueId: serializer.fromJson<int>(json['queueId']),
      source: serializer.fromJson<String>(json['source']),
      sender: serializer.fromJson<String?>(json['sender']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      body: serializer.fromJson<String>(json['body']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      processed: serializer.fromJson<bool>(json['processed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'queueId': serializer.toJson<int>(queueId),
      'source': serializer.toJson<String>(source),
      'sender': serializer.toJson<String?>(sender),
      'packageName': serializer.toJson<String?>(packageName),
      'body': serializer.toJson<String>(body),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'processed': serializer.toJson<bool>(processed),
    };
  }

  RawEvent copyWith({
    int? id,
    int? queueId,
    String? source,
    Value<String?> sender = const Value.absent(),
    Value<String?> packageName = const Value.absent(),
    String? body,
    int? receivedAt,
    bool? processed,
  }) => RawEvent(
    id: id ?? this.id,
    queueId: queueId ?? this.queueId,
    source: source ?? this.source,
    sender: sender.present ? sender.value : this.sender,
    packageName: packageName.present ? packageName.value : this.packageName,
    body: body ?? this.body,
    receivedAt: receivedAt ?? this.receivedAt,
    processed: processed ?? this.processed,
  );
  RawEvent copyWithCompanion(RawEventsCompanion data) {
    return RawEvent(
      id: data.id.present ? data.id.value : this.id,
      queueId: data.queueId.present ? data.queueId.value : this.queueId,
      source: data.source.present ? data.source.value : this.source,
      sender: data.sender.present ? data.sender.value : this.sender,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      body: data.body.present ? data.body.value : this.body,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      processed: data.processed.present ? data.processed.value : this.processed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawEvent(')
          ..write('id: $id, ')
          ..write('queueId: $queueId, ')
          ..write('source: $source, ')
          ..write('sender: $sender, ')
          ..write('packageName: $packageName, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('processed: $processed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    queueId,
    source,
    sender,
    packageName,
    body,
    receivedAt,
    processed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawEvent &&
          other.id == this.id &&
          other.queueId == this.queueId &&
          other.source == this.source &&
          other.sender == this.sender &&
          other.packageName == this.packageName &&
          other.body == this.body &&
          other.receivedAt == this.receivedAt &&
          other.processed == this.processed);
}

class RawEventsCompanion extends UpdateCompanion<RawEvent> {
  final Value<int> id;
  final Value<int> queueId;
  final Value<String> source;
  final Value<String?> sender;
  final Value<String?> packageName;
  final Value<String> body;
  final Value<int> receivedAt;
  final Value<bool> processed;
  const RawEventsCompanion({
    this.id = const Value.absent(),
    this.queueId = const Value.absent(),
    this.source = const Value.absent(),
    this.sender = const Value.absent(),
    this.packageName = const Value.absent(),
    this.body = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.processed = const Value.absent(),
  });
  RawEventsCompanion.insert({
    this.id = const Value.absent(),
    required int queueId,
    required String source,
    this.sender = const Value.absent(),
    this.packageName = const Value.absent(),
    required String body,
    required int receivedAt,
    this.processed = const Value.absent(),
  }) : queueId = Value(queueId),
       source = Value(source),
       body = Value(body),
       receivedAt = Value(receivedAt);
  static Insertable<RawEvent> custom({
    Expression<int>? id,
    Expression<int>? queueId,
    Expression<String>? source,
    Expression<String>? sender,
    Expression<String>? packageName,
    Expression<String>? body,
    Expression<int>? receivedAt,
    Expression<bool>? processed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (queueId != null) 'queue_id': queueId,
      if (source != null) 'source': source,
      if (sender != null) 'sender': sender,
      if (packageName != null) 'package_name': packageName,
      if (body != null) 'body': body,
      if (receivedAt != null) 'received_at': receivedAt,
      if (processed != null) 'processed': processed,
    });
  }

  RawEventsCompanion copyWith({
    Value<int>? id,
    Value<int>? queueId,
    Value<String>? source,
    Value<String?>? sender,
    Value<String?>? packageName,
    Value<String>? body,
    Value<int>? receivedAt,
    Value<bool>? processed,
  }) {
    return RawEventsCompanion(
      id: id ?? this.id,
      queueId: queueId ?? this.queueId,
      source: source ?? this.source,
      sender: sender ?? this.sender,
      packageName: packageName ?? this.packageName,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      processed: processed ?? this.processed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (queueId.present) {
      map['queue_id'] = Variable<int>(queueId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (processed.present) {
      map['processed'] = Variable<bool>(processed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawEventsCompanion(')
          ..write('id: $id, ')
          ..write('queueId: $queueId, ')
          ..write('source: $source, ')
          ..write('sender: $sender, ')
          ..write('packageName: $packageName, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('processed: $processed')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RawEventsTable rawEvents = $RawEventsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [rawEvents];
}

typedef $$RawEventsTableCreateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  required int queueId,
  required String source,
  Value<String?> sender,
  Value<String?> packageName,
  required String body,
  required int receivedAt,
  Value<bool> processed,
});
typedef $$RawEventsTableUpdateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  Value<int> queueId,
  Value<String> source,
  Value<String?> sender,
  Value<String?> packageName,
  Value<String> body,
  Value<int> receivedAt,
  Value<bool> processed,
});

class $$RawEventsTableFilterComposer
    extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableFilterComposer({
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

  ColumnFilters<int> get queueId => $composableBuilder(
    column: $table.queueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get processed => $composableBuilder(
    column: $table.processed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RawEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableOrderingComposer({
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

  ColumnOrderings<int> get queueId => $composableBuilder(
    column: $table.queueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get processed => $composableBuilder(
    column: $table.processed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RawEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get queueId =>
      $composableBuilder(column: $table.queueId, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get processed =>
      $composableBuilder(column: $table.processed, builder: (column) => column);
}

class $$RawEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawEventsTable,
          RawEvent,
          $$RawEventsTableFilterComposer,
          $$RawEventsTableOrderingComposer,
          $$RawEventsTableAnnotationComposer,
          $$RawEventsTableCreateCompanionBuilder,
          $$RawEventsTableUpdateCompanionBuilder,
          (RawEvent, BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>),
          RawEvent,
          PrefetchHooks Function()
        > {
  $$RawEventsTableTableManager(_$AppDatabase db, $RawEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> queueId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> sender = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<bool> processed = const Value.absent(),
              }) => RawEventsCompanion(
                id: id,
                queueId: queueId,
                source: source,
                sender: sender,
                packageName: packageName,
                body: body,
                receivedAt: receivedAt,
                processed: processed,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int queueId,
                required String source,
                Value<String?> sender = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                required String body,
                required int receivedAt,
                Value<bool> processed = const Value.absent(),
              }) => RawEventsCompanion.insert(
                id: id,
                queueId: queueId,
                source: source,
                sender: sender,
                packageName: packageName,
                body: body,
                receivedAt: receivedAt,
                processed: processed,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawEventsTable, RawEvent>(table),
                  BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>(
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

typedef $$RawEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawEventsTable,
      RawEvent,
      $$RawEventsTableFilterComposer,
      $$RawEventsTableOrderingComposer,
      $$RawEventsTableAnnotationComposer,
      $$RawEventsTableCreateCompanionBuilder,
      $$RawEventsTableUpdateCompanionBuilder,
      (RawEvent, BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>),
      RawEvent,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RawEventsTableTableManager get rawEvents =>
      $$RawEventsTableTableManager(_db, _db.rawEvents);
}
