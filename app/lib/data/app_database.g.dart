// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RawEventsTable extends RawEvents
    with TableInfo<$RawEventsTable, RawEventRow> {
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
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    Insertable<RawEventRow> instance, {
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
  RawEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      queueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queue_id'],
      ),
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

class RawEventRow extends DataClass implements Insertable<RawEventRow> {
  final int id;

  /// Native queue row id; null for events that did not come from the queue.
  /// UNIQUE makes re-importing a replayed row a no-op, which is what makes
  /// at-least-once delivery safe (SQLite allows many NULLs).
  final int? queueId;
  final String source;
  final String? sender;
  final String? packageName;
  final String body;

  /// Epoch milliseconds.
  final int receivedAt;
  final bool processed;
  const RawEventRow({
    required this.id,
    this.queueId,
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
    if (!nullToAbsent || queueId != null) {
      map['queue_id'] = Variable<int>(queueId);
    }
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
      queueId: queueId == null && nullToAbsent
          ? const Value.absent()
          : Value(queueId),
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

  factory RawEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawEventRow(
      id: serializer.fromJson<int>(json['id']),
      queueId: serializer.fromJson<int?>(json['queueId']),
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
      'queueId': serializer.toJson<int?>(queueId),
      'source': serializer.toJson<String>(source),
      'sender': serializer.toJson<String?>(sender),
      'packageName': serializer.toJson<String?>(packageName),
      'body': serializer.toJson<String>(body),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'processed': serializer.toJson<bool>(processed),
    };
  }

  RawEventRow copyWith({
    int? id,
    Value<int?> queueId = const Value.absent(),
    String? source,
    Value<String?> sender = const Value.absent(),
    Value<String?> packageName = const Value.absent(),
    String? body,
    int? receivedAt,
    bool? processed,
  }) => RawEventRow(
    id: id ?? this.id,
    queueId: queueId.present ? queueId.value : this.queueId,
    source: source ?? this.source,
    sender: sender.present ? sender.value : this.sender,
    packageName: packageName.present ? packageName.value : this.packageName,
    body: body ?? this.body,
    receivedAt: receivedAt ?? this.receivedAt,
    processed: processed ?? this.processed,
  );
  RawEventRow copyWithCompanion(RawEventsCompanion data) {
    return RawEventRow(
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
    return (StringBuffer('RawEventRow(')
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
      (other is RawEventRow &&
          other.id == this.id &&
          other.queueId == this.queueId &&
          other.source == this.source &&
          other.sender == this.sender &&
          other.packageName == this.packageName &&
          other.body == this.body &&
          other.receivedAt == this.receivedAt &&
          other.processed == this.processed);
}

class RawEventsCompanion extends UpdateCompanion<RawEventRow> {
  final Value<int> id;
  final Value<int?> queueId;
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
    this.queueId = const Value.absent(),
    required String source,
    this.sender = const Value.absent(),
    this.packageName = const Value.absent(),
    required String body,
    required int receivedAt,
    this.processed = const Value.absent(),
  }) : source = Value(source),
       body = Value(body),
       receivedAt = Value(receivedAt);
  static Insertable<RawEventRow> custom({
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
    Value<int?>? queueId,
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

class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankMeta = const VerificationMeta('bank');
  @override
  late final GeneratedColumn<String> bank = GeneratedColumn<String>(
    'bank',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    false,
    check: () => ComparableExpr(last4.length).isSmallerOrEqualValue(4),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultUpiMeta = const VerificationMeta(
    'isDefaultUpi',
  );
  @override
  late final GeneratedColumn<bool> isDefaultUpi = GeneratedColumn<bool>(
    'is_default_upi',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_upi" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nickname,
    bank,
    last4,
    isDefaultUpi,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    } else if (isInserting) {
      context.missing(_nicknameMeta);
    }
    if (data.containsKey('bank')) {
      context.handle(
        _bankMeta,
        bank.isAcceptableOrUnknown(data['bank']!, _bankMeta),
      );
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    } else if (isInserting) {
      context.missing(_last4Meta);
    }
    if (data.containsKey('is_default_upi')) {
      context.handle(
        _isDefaultUpiMeta,
        isDefaultUpi.isAcceptableOrUnknown(
          data['is_default_upi']!,
          _isDefaultUpiMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      bank: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank'],
      ),
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      )!,
      isDefaultUpi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_upi'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final int id;
  final String nickname;
  final String? bank;
  final String last4;
  final bool isDefaultUpi;
  const AccountRow({
    required this.id,
    required this.nickname,
    this.bank,
    required this.last4,
    required this.isDefaultUpi,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['nickname'] = Variable<String>(nickname);
    if (!nullToAbsent || bank != null) {
      map['bank'] = Variable<String>(bank);
    }
    map['last4'] = Variable<String>(last4);
    map['is_default_upi'] = Variable<bool>(isDefaultUpi);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      nickname: Value(nickname),
      bank: bank == null && nullToAbsent ? const Value.absent() : Value(bank),
      last4: Value(last4),
      isDefaultUpi: Value(isDefaultUpi),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<int>(json['id']),
      nickname: serializer.fromJson<String>(json['nickname']),
      bank: serializer.fromJson<String?>(json['bank']),
      last4: serializer.fromJson<String>(json['last4']),
      isDefaultUpi: serializer.fromJson<bool>(json['isDefaultUpi']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'nickname': serializer.toJson<String>(nickname),
      'bank': serializer.toJson<String?>(bank),
      'last4': serializer.toJson<String>(last4),
      'isDefaultUpi': serializer.toJson<bool>(isDefaultUpi),
    };
  }

  AccountRow copyWith({
    int? id,
    String? nickname,
    Value<String?> bank = const Value.absent(),
    String? last4,
    bool? isDefaultUpi,
  }) => AccountRow(
    id: id ?? this.id,
    nickname: nickname ?? this.nickname,
    bank: bank.present ? bank.value : this.bank,
    last4: last4 ?? this.last4,
    isDefaultUpi: isDefaultUpi ?? this.isDefaultUpi,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      bank: data.bank.present ? data.bank.value : this.bank,
      last4: data.last4.present ? data.last4.value : this.last4,
      isDefaultUpi: data.isDefaultUpi.present
          ? data.isDefaultUpi.value
          : this.isDefaultUpi,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('nickname: $nickname, ')
          ..write('bank: $bank, ')
          ..write('last4: $last4, ')
          ..write('isDefaultUpi: $isDefaultUpi')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nickname, bank, last4, isDefaultUpi);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.nickname == this.nickname &&
          other.bank == this.bank &&
          other.last4 == this.last4 &&
          other.isDefaultUpi == this.isDefaultUpi);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<int> id;
  final Value<String> nickname;
  final Value<String?> bank;
  final Value<String> last4;
  final Value<bool> isDefaultUpi;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.nickname = const Value.absent(),
    this.bank = const Value.absent(),
    this.last4 = const Value.absent(),
    this.isDefaultUpi = const Value.absent(),
  });
  AccountsCompanion.insert({
    this.id = const Value.absent(),
    required String nickname,
    this.bank = const Value.absent(),
    required String last4,
    this.isDefaultUpi = const Value.absent(),
  }) : nickname = Value(nickname),
       last4 = Value(last4);
  static Insertable<AccountRow> custom({
    Expression<int>? id,
    Expression<String>? nickname,
    Expression<String>? bank,
    Expression<String>? last4,
    Expression<bool>? isDefaultUpi,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nickname != null) 'nickname': nickname,
      if (bank != null) 'bank': bank,
      if (last4 != null) 'last4': last4,
      if (isDefaultUpi != null) 'is_default_upi': isDefaultUpi,
    });
  }

  AccountsCompanion copyWith({
    Value<int>? id,
    Value<String>? nickname,
    Value<String?>? bank,
    Value<String>? last4,
    Value<bool>? isDefaultUpi,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      bank: bank ?? this.bank,
      last4: last4 ?? this.last4,
      isDefaultUpi: isDefaultUpi ?? this.isDefaultUpi,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (bank.present) {
      map['bank'] = Variable<String>(bank.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (isDefaultUpi.present) {
      map['is_default_upi'] = Variable<bool>(isDefaultUpi.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('nickname: $nickname, ')
          ..write('bank: $bank, ')
          ..write('last4: $last4, ')
          ..write('isDefaultUpi: $isDefaultUpi')
          ..write(')'))
        .toString();
  }
}

class $TxnsTable extends Txns with TableInfo<$TxnsTable, TxnRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TxnsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<int> toAccountId = GeneratedColumn<int>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<int> date = GeneratedColumn<int>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _refNoMeta = const VerificationMeta('refNo');
  @override
  late final GeneratedColumn<String> refNo = GeneratedColumn<String>(
    'ref_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editedByUserMeta = const VerificationMeta(
    'editedByUser',
  );
  @override
  late final GeneratedColumn<bool> editedByUser = GeneratedColumn<bool>(
    'edited_by_user',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("edited_by_user" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _verifiedMeta = const VerificationMeta(
    'verified',
  );
  @override
  late final GeneratedColumn<bool> verified = GeneratedColumn<bool>(
    'verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("verified" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _excludedByStatementMeta =
      const VerificationMeta('excludedByStatement');
  @override
  late final GeneratedColumn<bool> excludedByStatement = GeneratedColumn<bool>(
    'excluded_by_statement',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("excluded_by_statement" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rawEventIdMeta = const VerificationMeta(
    'rawEventId',
  );
  @override
  late final GeneratedColumn<int> rawEventId = GeneratedColumn<int>(
    'raw_event_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES raw_events (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    toAccountId,
    type,
    amountPaise,
    date,
    category,
    merchant,
    note,
    refNo,
    editedByUser,
    source,
    verified,
    excludedByStatement,
    rawEventId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'txns';
  @override
  VerificationContext validateIntegrity(
    Insertable<TxnRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('ref_no')) {
      context.handle(
        _refNoMeta,
        refNo.isAcceptableOrUnknown(data['ref_no']!, _refNoMeta),
      );
    }
    if (data.containsKey('edited_by_user')) {
      context.handle(
        _editedByUserMeta,
        editedByUser.isAcceptableOrUnknown(
          data['edited_by_user']!,
          _editedByUserMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('verified')) {
      context.handle(
        _verifiedMeta,
        verified.isAcceptableOrUnknown(data['verified']!, _verifiedMeta),
      );
    }
    if (data.containsKey('excluded_by_statement')) {
      context.handle(
        _excludedByStatementMeta,
        excludedByStatement.isAcceptableOrUnknown(
          data['excluded_by_statement']!,
          _excludedByStatementMeta,
        ),
      );
    }
    if (data.containsKey('raw_event_id')) {
      context.handle(
        _rawEventIdMeta,
        rawEventId.isAcceptableOrUnknown(
          data['raw_event_id']!,
          _rawEventIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TxnRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxnRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_account_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      refNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ref_no'],
      ),
      editedByUser: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}edited_by_user'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      verified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}verified'],
      )!,
      excludedByStatement: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}excluded_by_statement'],
      )!,
      rawEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}raw_event_id'],
      ),
    );
  }

  @override
  $TxnsTable createAlias(String alias) {
    return $TxnsTable(attachedDatabase, alias);
  }
}

class TxnRow extends DataClass implements Insertable<TxnRow> {
  final int id;

  /// Deliberately not a foreign key: unmatched transactions use account 0,
  /// which has no row.
  final int accountId;
  final int? toAccountId;
  final String type;
  final int amountPaise;
  final int date;
  final String category;
  final String? merchant;
  final String? note;
  final String? refNo;
  final bool editedByUser;
  final String source;
  final bool verified;
  final bool excludedByStatement;

  /// The capture that created this transaction. UNIQUE: a raw event can create
  /// at most one transaction, so a replay cannot duplicate it even if the
  /// `processed` flag were lost.
  final int? rawEventId;
  const TxnRow({
    required this.id,
    required this.accountId,
    this.toAccountId,
    required this.type,
    required this.amountPaise,
    required this.date,
    required this.category,
    this.merchant,
    this.note,
    this.refNo,
    required this.editedByUser,
    required this.source,
    required this.verified,
    required this.excludedByStatement,
    this.rawEventId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<int>(toAccountId);
    }
    map['type'] = Variable<String>(type);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['date'] = Variable<int>(date);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || refNo != null) {
      map['ref_no'] = Variable<String>(refNo);
    }
    map['edited_by_user'] = Variable<bool>(editedByUser);
    map['source'] = Variable<String>(source);
    map['verified'] = Variable<bool>(verified);
    map['excluded_by_statement'] = Variable<bool>(excludedByStatement);
    if (!nullToAbsent || rawEventId != null) {
      map['raw_event_id'] = Variable<int>(rawEventId);
    }
    return map;
  }

  TxnsCompanion toCompanion(bool nullToAbsent) {
    return TxnsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      type: Value(type),
      amountPaise: Value(amountPaise),
      date: Value(date),
      category: Value(category),
      merchant: merchant == null && nullToAbsent
          ? const Value.absent()
          : Value(merchant),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      refNo: refNo == null && nullToAbsent
          ? const Value.absent()
          : Value(refNo),
      editedByUser: Value(editedByUser),
      source: Value(source),
      verified: Value(verified),
      excludedByStatement: Value(excludedByStatement),
      rawEventId: rawEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(rawEventId),
    );
  }

  factory TxnRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxnRow(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      toAccountId: serializer.fromJson<int?>(json['toAccountId']),
      type: serializer.fromJson<String>(json['type']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      date: serializer.fromJson<int>(json['date']),
      category: serializer.fromJson<String>(json['category']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      note: serializer.fromJson<String?>(json['note']),
      refNo: serializer.fromJson<String?>(json['refNo']),
      editedByUser: serializer.fromJson<bool>(json['editedByUser']),
      source: serializer.fromJson<String>(json['source']),
      verified: serializer.fromJson<bool>(json['verified']),
      excludedByStatement: serializer.fromJson<bool>(
        json['excludedByStatement'],
      ),
      rawEventId: serializer.fromJson<int?>(json['rawEventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'toAccountId': serializer.toJson<int?>(toAccountId),
      'type': serializer.toJson<String>(type),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'date': serializer.toJson<int>(date),
      'category': serializer.toJson<String>(category),
      'merchant': serializer.toJson<String?>(merchant),
      'note': serializer.toJson<String?>(note),
      'refNo': serializer.toJson<String?>(refNo),
      'editedByUser': serializer.toJson<bool>(editedByUser),
      'source': serializer.toJson<String>(source),
      'verified': serializer.toJson<bool>(verified),
      'excludedByStatement': serializer.toJson<bool>(excludedByStatement),
      'rawEventId': serializer.toJson<int?>(rawEventId),
    };
  }

  TxnRow copyWith({
    int? id,
    int? accountId,
    Value<int?> toAccountId = const Value.absent(),
    String? type,
    int? amountPaise,
    int? date,
    String? category,
    Value<String?> merchant = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> refNo = const Value.absent(),
    bool? editedByUser,
    String? source,
    bool? verified,
    bool? excludedByStatement,
    Value<int?> rawEventId = const Value.absent(),
  }) => TxnRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    type: type ?? this.type,
    amountPaise: amountPaise ?? this.amountPaise,
    date: date ?? this.date,
    category: category ?? this.category,
    merchant: merchant.present ? merchant.value : this.merchant,
    note: note.present ? note.value : this.note,
    refNo: refNo.present ? refNo.value : this.refNo,
    editedByUser: editedByUser ?? this.editedByUser,
    source: source ?? this.source,
    verified: verified ?? this.verified,
    excludedByStatement: excludedByStatement ?? this.excludedByStatement,
    rawEventId: rawEventId.present ? rawEventId.value : this.rawEventId,
  );
  TxnRow copyWithCompanion(TxnsCompanion data) {
    return TxnRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      type: data.type.present ? data.type.value : this.type,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      date: data.date.present ? data.date.value : this.date,
      category: data.category.present ? data.category.value : this.category,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      note: data.note.present ? data.note.value : this.note,
      refNo: data.refNo.present ? data.refNo.value : this.refNo,
      editedByUser: data.editedByUser.present
          ? data.editedByUser.value
          : this.editedByUser,
      source: data.source.present ? data.source.value : this.source,
      verified: data.verified.present ? data.verified.value : this.verified,
      excludedByStatement: data.excludedByStatement.present
          ? data.excludedByStatement.value
          : this.excludedByStatement,
      rawEventId: data.rawEventId.present
          ? data.rawEventId.value
          : this.rawEventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxnRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('type: $type, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('date: $date, ')
          ..write('category: $category, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('refNo: $refNo, ')
          ..write('editedByUser: $editedByUser, ')
          ..write('source: $source, ')
          ..write('verified: $verified, ')
          ..write('excludedByStatement: $excludedByStatement, ')
          ..write('rawEventId: $rawEventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    toAccountId,
    type,
    amountPaise,
    date,
    category,
    merchant,
    note,
    refNo,
    editedByUser,
    source,
    verified,
    excludedByStatement,
    rawEventId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxnRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.type == this.type &&
          other.amountPaise == this.amountPaise &&
          other.date == this.date &&
          other.category == this.category &&
          other.merchant == this.merchant &&
          other.note == this.note &&
          other.refNo == this.refNo &&
          other.editedByUser == this.editedByUser &&
          other.source == this.source &&
          other.verified == this.verified &&
          other.excludedByStatement == this.excludedByStatement &&
          other.rawEventId == this.rawEventId);
}

class TxnsCompanion extends UpdateCompanion<TxnRow> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<int?> toAccountId;
  final Value<String> type;
  final Value<int> amountPaise;
  final Value<int> date;
  final Value<String> category;
  final Value<String?> merchant;
  final Value<String?> note;
  final Value<String?> refNo;
  final Value<bool> editedByUser;
  final Value<String> source;
  final Value<bool> verified;
  final Value<bool> excludedByStatement;
  final Value<int?> rawEventId;
  const TxnsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.type = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.date = const Value.absent(),
    this.category = const Value.absent(),
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.refNo = const Value.absent(),
    this.editedByUser = const Value.absent(),
    this.source = const Value.absent(),
    this.verified = const Value.absent(),
    this.excludedByStatement = const Value.absent(),
    this.rawEventId = const Value.absent(),
  });
  TxnsCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    this.toAccountId = const Value.absent(),
    required String type,
    required int amountPaise,
    required int date,
    required String category,
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.refNo = const Value.absent(),
    this.editedByUser = const Value.absent(),
    required String source,
    this.verified = const Value.absent(),
    this.excludedByStatement = const Value.absent(),
    this.rawEventId = const Value.absent(),
  }) : accountId = Value(accountId),
       type = Value(type),
       amountPaise = Value(amountPaise),
       date = Value(date),
       category = Value(category),
       source = Value(source);
  static Insertable<TxnRow> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<int>? toAccountId,
    Expression<String>? type,
    Expression<int>? amountPaise,
    Expression<int>? date,
    Expression<String>? category,
    Expression<String>? merchant,
    Expression<String>? note,
    Expression<String>? refNo,
    Expression<bool>? editedByUser,
    Expression<String>? source,
    Expression<bool>? verified,
    Expression<bool>? excludedByStatement,
    Expression<int>? rawEventId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (type != null) 'type': type,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (date != null) 'date': date,
      if (category != null) 'category': category,
      if (merchant != null) 'merchant': merchant,
      if (note != null) 'note': note,
      if (refNo != null) 'ref_no': refNo,
      if (editedByUser != null) 'edited_by_user': editedByUser,
      if (source != null) 'source': source,
      if (verified != null) 'verified': verified,
      if (excludedByStatement != null)
        'excluded_by_statement': excludedByStatement,
      if (rawEventId != null) 'raw_event_id': rawEventId,
    });
  }

  TxnsCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<int?>? toAccountId,
    Value<String>? type,
    Value<int>? amountPaise,
    Value<int>? date,
    Value<String>? category,
    Value<String?>? merchant,
    Value<String?>? note,
    Value<String?>? refNo,
    Value<bool>? editedByUser,
    Value<String>? source,
    Value<bool>? verified,
    Value<bool>? excludedByStatement,
    Value<int?>? rawEventId,
  }) {
    return TxnsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      date: date ?? this.date,
      category: category ?? this.category,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      refNo: refNo ?? this.refNo,
      editedByUser: editedByUser ?? this.editedByUser,
      source: source ?? this.source,
      verified: verified ?? this.verified,
      excludedByStatement: excludedByStatement ?? this.excludedByStatement,
      rawEventId: rawEventId ?? this.rawEventId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<int>(toAccountId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (date.present) {
      map['date'] = Variable<int>(date.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (refNo.present) {
      map['ref_no'] = Variable<String>(refNo.value);
    }
    if (editedByUser.present) {
      map['edited_by_user'] = Variable<bool>(editedByUser.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (verified.present) {
      map['verified'] = Variable<bool>(verified.value);
    }
    if (excludedByStatement.present) {
      map['excluded_by_statement'] = Variable<bool>(excludedByStatement.value);
    }
    if (rawEventId.present) {
      map['raw_event_id'] = Variable<int>(rawEventId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TxnsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('type: $type, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('date: $date, ')
          ..write('category: $category, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('refNo: $refNo, ')
          ..write('editedByUser: $editedByUser, ')
          ..write('source: $source, ')
          ..write('verified: $verified, ')
          ..write('excludedByStatement: $excludedByStatement, ')
          ..write('rawEventId: $rawEventId')
          ..write(')'))
        .toString();
  }
}

class $MonthStatusesTable extends MonthStatuses
    with TableInfo<$MonthStatusesTable, MonthStatusRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthStatusesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<int> month = GeneratedColumn<int>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('estimated'),
  );
  static const VerificationMeta _openingBalPaiseMeta = const VerificationMeta(
    'openingBalPaise',
  );
  @override
  late final GeneratedColumn<int> openingBalPaise = GeneratedColumn<int>(
    'opening_bal_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closingBalPaiseMeta = const VerificationMeta(
    'closingBalPaise',
  );
  @override
  late final GeneratedColumn<int> closingBalPaise = GeneratedColumn<int>(
    'closing_bal_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchedMeta = const VerificationMeta(
    'matched',
  );
  @override
  late final GeneratedColumn<int> matched = GeneratedColumn<int>(
    'matched',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _addedMeta = const VerificationMeta('added');
  @override
  late final GeneratedColumn<int> added = GeneratedColumn<int>(
    'added',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _removedMeta = const VerificationMeta(
    'removed',
  );
  @override
  late final GeneratedColumn<int> removed = GeneratedColumn<int>(
    'removed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    year,
    month,
    state,
    openingBalPaise,
    closingBalPaise,
    matched,
    added,
    removed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'month_statuses';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthStatusRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('opening_bal_paise')) {
      context.handle(
        _openingBalPaiseMeta,
        openingBalPaise.isAcceptableOrUnknown(
          data['opening_bal_paise']!,
          _openingBalPaiseMeta,
        ),
      );
    }
    if (data.containsKey('closing_bal_paise')) {
      context.handle(
        _closingBalPaiseMeta,
        closingBalPaise.isAcceptableOrUnknown(
          data['closing_bal_paise']!,
          _closingBalPaiseMeta,
        ),
      );
    }
    if (data.containsKey('matched')) {
      context.handle(
        _matchedMeta,
        matched.isAcceptableOrUnknown(data['matched']!, _matchedMeta),
      );
    }
    if (data.containsKey('added')) {
      context.handle(
        _addedMeta,
        added.isAcceptableOrUnknown(data['added']!, _addedMeta),
      );
    }
    if (data.containsKey('removed')) {
      context.handle(
        _removedMeta,
        removed.isAcceptableOrUnknown(data['removed']!, _removedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, year, month};
  @override
  MonthStatusRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthStatusRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      openingBalPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_bal_paise'],
      ),
      closingBalPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closing_bal_paise'],
      ),
      matched: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matched'],
      )!,
      added: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added'],
      )!,
      removed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}removed'],
      )!,
    );
  }

  @override
  $MonthStatusesTable createAlias(String alias) {
    return $MonthStatusesTable(attachedDatabase, alias);
  }
}

class MonthStatusRow extends DataClass implements Insertable<MonthStatusRow> {
  final int accountId;
  final int year;
  final int month;
  final String state;
  final int? openingBalPaise;
  final int? closingBalPaise;
  final int matched;
  final int added;
  final int removed;
  const MonthStatusRow({
    required this.accountId,
    required this.year,
    required this.month,
    required this.state,
    this.openingBalPaise,
    this.closingBalPaise,
    required this.matched,
    required this.added,
    required this.removed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<int>(accountId);
    map['year'] = Variable<int>(year);
    map['month'] = Variable<int>(month);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || openingBalPaise != null) {
      map['opening_bal_paise'] = Variable<int>(openingBalPaise);
    }
    if (!nullToAbsent || closingBalPaise != null) {
      map['closing_bal_paise'] = Variable<int>(closingBalPaise);
    }
    map['matched'] = Variable<int>(matched);
    map['added'] = Variable<int>(added);
    map['removed'] = Variable<int>(removed);
    return map;
  }

  MonthStatusesCompanion toCompanion(bool nullToAbsent) {
    return MonthStatusesCompanion(
      accountId: Value(accountId),
      year: Value(year),
      month: Value(month),
      state: Value(state),
      openingBalPaise: openingBalPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(openingBalPaise),
      closingBalPaise: closingBalPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(closingBalPaise),
      matched: Value(matched),
      added: Value(added),
      removed: Value(removed),
    );
  }

  factory MonthStatusRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthStatusRow(
      accountId: serializer.fromJson<int>(json['accountId']),
      year: serializer.fromJson<int>(json['year']),
      month: serializer.fromJson<int>(json['month']),
      state: serializer.fromJson<String>(json['state']),
      openingBalPaise: serializer.fromJson<int?>(json['openingBalPaise']),
      closingBalPaise: serializer.fromJson<int?>(json['closingBalPaise']),
      matched: serializer.fromJson<int>(json['matched']),
      added: serializer.fromJson<int>(json['added']),
      removed: serializer.fromJson<int>(json['removed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<int>(accountId),
      'year': serializer.toJson<int>(year),
      'month': serializer.toJson<int>(month),
      'state': serializer.toJson<String>(state),
      'openingBalPaise': serializer.toJson<int?>(openingBalPaise),
      'closingBalPaise': serializer.toJson<int?>(closingBalPaise),
      'matched': serializer.toJson<int>(matched),
      'added': serializer.toJson<int>(added),
      'removed': serializer.toJson<int>(removed),
    };
  }

  MonthStatusRow copyWith({
    int? accountId,
    int? year,
    int? month,
    String? state,
    Value<int?> openingBalPaise = const Value.absent(),
    Value<int?> closingBalPaise = const Value.absent(),
    int? matched,
    int? added,
    int? removed,
  }) => MonthStatusRow(
    accountId: accountId ?? this.accountId,
    year: year ?? this.year,
    month: month ?? this.month,
    state: state ?? this.state,
    openingBalPaise: openingBalPaise.present
        ? openingBalPaise.value
        : this.openingBalPaise,
    closingBalPaise: closingBalPaise.present
        ? closingBalPaise.value
        : this.closingBalPaise,
    matched: matched ?? this.matched,
    added: added ?? this.added,
    removed: removed ?? this.removed,
  );
  MonthStatusRow copyWithCompanion(MonthStatusesCompanion data) {
    return MonthStatusRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      state: data.state.present ? data.state.value : this.state,
      openingBalPaise: data.openingBalPaise.present
          ? data.openingBalPaise.value
          : this.openingBalPaise,
      closingBalPaise: data.closingBalPaise.present
          ? data.closingBalPaise.value
          : this.closingBalPaise,
      matched: data.matched.present ? data.matched.value : this.matched,
      added: data.added.present ? data.added.value : this.added,
      removed: data.removed.present ? data.removed.value : this.removed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthStatusRow(')
          ..write('accountId: $accountId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('state: $state, ')
          ..write('openingBalPaise: $openingBalPaise, ')
          ..write('closingBalPaise: $closingBalPaise, ')
          ..write('matched: $matched, ')
          ..write('added: $added, ')
          ..write('removed: $removed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    year,
    month,
    state,
    openingBalPaise,
    closingBalPaise,
    matched,
    added,
    removed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthStatusRow &&
          other.accountId == this.accountId &&
          other.year == this.year &&
          other.month == this.month &&
          other.state == this.state &&
          other.openingBalPaise == this.openingBalPaise &&
          other.closingBalPaise == this.closingBalPaise &&
          other.matched == this.matched &&
          other.added == this.added &&
          other.removed == this.removed);
}

class MonthStatusesCompanion extends UpdateCompanion<MonthStatusRow> {
  final Value<int> accountId;
  final Value<int> year;
  final Value<int> month;
  final Value<String> state;
  final Value<int?> openingBalPaise;
  final Value<int?> closingBalPaise;
  final Value<int> matched;
  final Value<int> added;
  final Value<int> removed;
  final Value<int> rowid;
  const MonthStatusesCompanion({
    this.accountId = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.state = const Value.absent(),
    this.openingBalPaise = const Value.absent(),
    this.closingBalPaise = const Value.absent(),
    this.matched = const Value.absent(),
    this.added = const Value.absent(),
    this.removed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthStatusesCompanion.insert({
    required int accountId,
    required int year,
    required int month,
    this.state = const Value.absent(),
    this.openingBalPaise = const Value.absent(),
    this.closingBalPaise = const Value.absent(),
    this.matched = const Value.absent(),
    this.added = const Value.absent(),
    this.removed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       year = Value(year),
       month = Value(month);
  static Insertable<MonthStatusRow> custom({
    Expression<int>? accountId,
    Expression<int>? year,
    Expression<int>? month,
    Expression<String>? state,
    Expression<int>? openingBalPaise,
    Expression<int>? closingBalPaise,
    Expression<int>? matched,
    Expression<int>? added,
    Expression<int>? removed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (state != null) 'state': state,
      if (openingBalPaise != null) 'opening_bal_paise': openingBalPaise,
      if (closingBalPaise != null) 'closing_bal_paise': closingBalPaise,
      if (matched != null) 'matched': matched,
      if (added != null) 'added': added,
      if (removed != null) 'removed': removed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthStatusesCompanion copyWith({
    Value<int>? accountId,
    Value<int>? year,
    Value<int>? month,
    Value<String>? state,
    Value<int?>? openingBalPaise,
    Value<int?>? closingBalPaise,
    Value<int>? matched,
    Value<int>? added,
    Value<int>? removed,
    Value<int>? rowid,
  }) {
    return MonthStatusesCompanion(
      accountId: accountId ?? this.accountId,
      year: year ?? this.year,
      month: month ?? this.month,
      state: state ?? this.state,
      openingBalPaise: openingBalPaise ?? this.openingBalPaise,
      closingBalPaise: closingBalPaise ?? this.closingBalPaise,
      matched: matched ?? this.matched,
      added: added ?? this.added,
      removed: removed ?? this.removed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<int>(month.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (openingBalPaise.present) {
      map['opening_bal_paise'] = Variable<int>(openingBalPaise.value);
    }
    if (closingBalPaise.present) {
      map['closing_bal_paise'] = Variable<int>(closingBalPaise.value);
    }
    if (matched.present) {
      map['matched'] = Variable<int>(matched.value);
    }
    if (added.present) {
      map['added'] = Variable<int>(added.value);
    }
    if (removed.present) {
      map['removed'] = Variable<int>(removed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthStatusesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('state: $state, ')
          ..write('openingBalPaise: $openingBalPaise, ')
          ..write('closingBalPaise: $closingBalPaise, ')
          ..write('matched: $matched, ')
          ..write('added: $added, ')
          ..write('removed: $removed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(AppSettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RawEventsTable rawEvents = $RawEventsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $TxnsTable txns = $TxnsTable(this);
  late final $MonthStatusesTable monthStatuses = $MonthStatusesTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index txnsDate = Index(
    'txns_date',
    'CREATE INDEX txns_date ON txns (date)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    rawEvents,
    accounts,
    txns,
    monthStatuses,
    appSettings,
    txnsDate,
  ];
}

typedef $$RawEventsTableCreateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  Value<int?> queueId,
  required String source,
  Value<String?> sender,
  Value<String?> packageName,
  required String body,
  required int receivedAt,
  Value<bool> processed,
});
typedef $$RawEventsTableUpdateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  Value<int?> queueId,
  Value<String> source,
  Value<String?> sender,
  Value<String?> packageName,
  Value<String> body,
  Value<int> receivedAt,
  Value<bool> processed,
});

final class $$RawEventsTableReferences
    extends BaseReferences<_$AppDatabase, $RawEventsTable, RawEventRow> {
  $$RawEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TxnsTable, List<TxnRow>> _txnsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.txns,
    aliasName: 'raw_events__id__txns__raw_event_id',
  );

  $$TxnsTableProcessedTableManager get txnsRefs {
    final manager = $$TxnsTableTableManager(
      $_db,
      $_db.txns,
    ).filter((f) => f.rawEventId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_txnsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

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

  Expression<bool> txnsRefs(
    Expression<bool> Function($$TxnsTableFilterComposer f) f,
  ) {
    final $$TxnsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.txns,
      getReferencedColumn: (t) => t.rawEventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TxnsTableFilterComposer(
            $db: $db,
            $table: $db.txns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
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

  Expression<T> txnsRefs<T extends Object>(
    Expression<T> Function($$TxnsTableAnnotationComposer a) f,
  ) {
    final $$TxnsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.txns,
      getReferencedColumn: (t) => t.rawEventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TxnsTableAnnotationComposer(
            $db: $db,
            $table: $db.txns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawEventsTable,
          RawEventRow,
          $$RawEventsTableFilterComposer,
          $$RawEventsTableOrderingComposer,
          $$RawEventsTableAnnotationComposer,
          $$RawEventsTableCreateCompanionBuilder,
          $$RawEventsTableUpdateCompanionBuilder,
          (RawEventRow, $$RawEventsTableReferences),
          RawEventRow,
          PrefetchHooks Function({bool txnsRefs})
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
                Value<int?> queueId = const Value.absent(),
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
                Value<int?> queueId = const Value.absent(),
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
                  e.readTable<$RawEventsTable, RawEventRow>(table),
                  $$RawEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({txnsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (txnsRefs) db.txns],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (txnsRefs)
                    await $_getPrefetchedDataByColumns<
                      RawEventRow,
                      $RawEventsTable,
                      TxnRow,
                      $TxnsTable
                    >(
                      currentTable: table,
                      referencedTable: $$RawEventsTableReferences
                          ._txnsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$RawEventsTableReferences(db, table, p0).txnsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'raw_event_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$RawEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawEventsTable,
      RawEventRow,
      $$RawEventsTableFilterComposer,
      $$RawEventsTableOrderingComposer,
      $$RawEventsTableAnnotationComposer,
      $$RawEventsTableCreateCompanionBuilder,
      $$RawEventsTableUpdateCompanionBuilder,
      (RawEventRow, $$RawEventsTableReferences),
      RawEventRow,
      PrefetchHooks Function({bool txnsRefs})
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  Value<int> id,
  required String nickname,
  Value<String?> bank,
  required String last4,
  Value<bool> isDefaultUpi,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<int> id,
  Value<String> nickname,
  Value<String?> bank,
  Value<String> last4,
  Value<bool> isDefaultUpi,
});

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultUpi => $composableBuilder(
    column: $table.isDefaultUpi,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultUpi => $composableBuilder(
    column: $table.isDefaultUpi,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get bank =>
      $composableBuilder(column: $table.bank, builder: (column) => column);

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<bool> get isDefaultUpi => $composableBuilder(
    column: $table.isDefaultUpi,
    builder: (column) => column,
  );
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (
            AccountRow,
            BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>,
          ),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> bank = const Value.absent(),
                Value<String> last4 = const Value.absent(),
                Value<bool> isDefaultUpi = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                nickname: nickname,
                bank: bank,
                last4: last4,
                isDefaultUpi: isDefaultUpi,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String nickname,
                Value<String?> bank = const Value.absent(),
                required String last4,
                Value<bool> isDefaultUpi = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                nickname: nickname,
                bank: bank,
                last4: last4,
                isDefaultUpi: isDefaultUpi,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>(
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

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
      AccountRow,
      PrefetchHooks Function()
    >;
typedef $$TxnsTableCreateCompanionBuilder = TxnsCompanion Function({
  Value<int> id,
  required int accountId,
  Value<int?> toAccountId,
  required String type,
  required int amountPaise,
  required int date,
  required String category,
  Value<String?> merchant,
  Value<String?> note,
  Value<String?> refNo,
  Value<bool> editedByUser,
  required String source,
  Value<bool> verified,
  Value<bool> excludedByStatement,
  Value<int?> rawEventId,
});
typedef $$TxnsTableUpdateCompanionBuilder = TxnsCompanion Function({
  Value<int> id,
  Value<int> accountId,
  Value<int?> toAccountId,
  Value<String> type,
  Value<int> amountPaise,
  Value<int> date,
  Value<String> category,
  Value<String?> merchant,
  Value<String?> note,
  Value<String?> refNo,
  Value<bool> editedByUser,
  Value<String> source,
  Value<bool> verified,
  Value<bool> excludedByStatement,
  Value<int?> rawEventId,
});

final class $$TxnsTableReferences
    extends BaseReferences<_$AppDatabase, $TxnsTable, TxnRow> {
  $$TxnsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RawEventsTable _rawEventIdTable(_$AppDatabase db) =>
      db.rawEvents.createAlias('txns__raw_event_id__raw_events__id');

  $$RawEventsTableProcessedTableManager? get rawEventId {
    final $_column = $_itemColumn<int>('raw_event_id');
    if ($_column == null) return null;
    final manager = $$RawEventsTableTableManager(
      $_db,
      $_db.rawEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_rawEventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TxnsTableFilterComposer extends Composer<_$AppDatabase, $TxnsTable> {
  $$TxnsTableFilterComposer({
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

  ColumnFilters<int> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get editedByUser => $composableBuilder(
    column: $table.editedByUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get verified => $composableBuilder(
    column: $table.verified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get excludedByStatement => $composableBuilder(
    column: $table.excludedByStatement,
    builder: (column) => ColumnFilters(column),
  );

  $$RawEventsTableFilterComposer get rawEventId {
    final $$RawEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableFilterComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TxnsTableOrderingComposer extends Composer<_$AppDatabase, $TxnsTable> {
  $$TxnsTableOrderingComposer({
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

  ColumnOrderings<int> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get editedByUser => $composableBuilder(
    column: $table.editedByUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get verified => $composableBuilder(
    column: $table.verified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get excludedByStatement => $composableBuilder(
    column: $table.excludedByStatement,
    builder: (column) => ColumnOrderings(column),
  );

  $$RawEventsTableOrderingComposer get rawEventId {
    final $$RawEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableOrderingComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TxnsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TxnsTable> {
  $$TxnsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get refNo =>
      $composableBuilder(column: $table.refNo, builder: (column) => column);

  GeneratedColumn<bool> get editedByUser => $composableBuilder(
    column: $table.editedByUser,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => column);

  GeneratedColumn<bool> get excludedByStatement => $composableBuilder(
    column: $table.excludedByStatement,
    builder: (column) => column,
  );

  $$RawEventsTableAnnotationComposer get rawEventId {
    final $$RawEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TxnsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TxnsTable,
          TxnRow,
          $$TxnsTableFilterComposer,
          $$TxnsTableOrderingComposer,
          $$TxnsTableAnnotationComposer,
          $$TxnsTableCreateCompanionBuilder,
          $$TxnsTableUpdateCompanionBuilder,
          (TxnRow, $$TxnsTableReferences),
          TxnRow,
          PrefetchHooks Function({bool rawEventId})
        > {
  $$TxnsTableTableManager(_$AppDatabase db, $TxnsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TxnsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TxnsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TxnsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<int?> toAccountId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<int> date = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<bool> editedByUser = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool> verified = const Value.absent(),
                Value<bool> excludedByStatement = const Value.absent(),
                Value<int?> rawEventId = const Value.absent(),
              }) => TxnsCompanion(
                id: id,
                accountId: accountId,
                toAccountId: toAccountId,
                type: type,
                amountPaise: amountPaise,
                date: date,
                category: category,
                merchant: merchant,
                note: note,
                refNo: refNo,
                editedByUser: editedByUser,
                source: source,
                verified: verified,
                excludedByStatement: excludedByStatement,
                rawEventId: rawEventId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                Value<int?> toAccountId = const Value.absent(),
                required String type,
                required int amountPaise,
                required int date,
                required String category,
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<bool> editedByUser = const Value.absent(),
                required String source,
                Value<bool> verified = const Value.absent(),
                Value<bool> excludedByStatement = const Value.absent(),
                Value<int?> rawEventId = const Value.absent(),
              }) => TxnsCompanion.insert(
                id: id,
                accountId: accountId,
                toAccountId: toAccountId,
                type: type,
                amountPaise: amountPaise,
                date: date,
                category: category,
                merchant: merchant,
                note: note,
                refNo: refNo,
                editedByUser: editedByUser,
                source: source,
                verified: verified,
                excludedByStatement: excludedByStatement,
                rawEventId: rawEventId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TxnsTable, TxnRow>(table),
                  $$TxnsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({rawEventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (rawEventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.rawEventId,
                        referencedTable: $$TxnsTableReferences._rawEventIdTable(
                          db,
                        ),
                        referencedColumn: $$TxnsTableReferences
                            ._rawEventIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TxnsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TxnsTable,
      TxnRow,
      $$TxnsTableFilterComposer,
      $$TxnsTableOrderingComposer,
      $$TxnsTableAnnotationComposer,
      $$TxnsTableCreateCompanionBuilder,
      $$TxnsTableUpdateCompanionBuilder,
      (TxnRow, $$TxnsTableReferences),
      TxnRow,
      PrefetchHooks Function({bool rawEventId})
    >;
typedef $$MonthStatusesTableCreateCompanionBuilder =
    MonthStatusesCompanion Function({
      required int accountId,
      required int year,
      required int month,
      Value<String> state,
      Value<int?> openingBalPaise,
      Value<int?> closingBalPaise,
      Value<int> matched,
      Value<int> added,
      Value<int> removed,
      Value<int> rowid,
    });
typedef $$MonthStatusesTableUpdateCompanionBuilder =
    MonthStatusesCompanion Function({
      Value<int> accountId,
      Value<int> year,
      Value<int> month,
      Value<String> state,
      Value<int?> openingBalPaise,
      Value<int?> closingBalPaise,
      Value<int> matched,
      Value<int> added,
      Value<int> removed,
      Value<int> rowid,
    });

class $$MonthStatusesTableFilterComposer
    extends Composer<_$AppDatabase, $MonthStatusesTable> {
  $$MonthStatusesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openingBalPaise => $composableBuilder(
    column: $table.openingBalPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get closingBalPaise => $composableBuilder(
    column: $table.closingBalPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matched => $composableBuilder(
    column: $table.matched,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get added => $composableBuilder(
    column: $table.added,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MonthStatusesTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthStatusesTable> {
  $$MonthStatusesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalPaise => $composableBuilder(
    column: $table.openingBalPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closingBalPaise => $composableBuilder(
    column: $table.closingBalPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matched => $composableBuilder(
    column: $table.matched,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get added => $composableBuilder(
    column: $table.added,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MonthStatusesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthStatusesTable> {
  $$MonthStatusesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get openingBalPaise => $composableBuilder(
    column: $table.openingBalPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get closingBalPaise => $composableBuilder(
    column: $table.closingBalPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get matched =>
      $composableBuilder(column: $table.matched, builder: (column) => column);

  GeneratedColumn<int> get added =>
      $composableBuilder(column: $table.added, builder: (column) => column);

  GeneratedColumn<int> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => column);
}

class $$MonthStatusesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthStatusesTable,
          MonthStatusRow,
          $$MonthStatusesTableFilterComposer,
          $$MonthStatusesTableOrderingComposer,
          $$MonthStatusesTableAnnotationComposer,
          $$MonthStatusesTableCreateCompanionBuilder,
          $$MonthStatusesTableUpdateCompanionBuilder,
          (
            MonthStatusRow,
            BaseReferences<_$AppDatabase, $MonthStatusesTable, MonthStatusRow>,
          ),
          MonthStatusRow,
          PrefetchHooks Function()
        > {
  $$MonthStatusesTableTableManager(_$AppDatabase db, $MonthStatusesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthStatusesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthStatusesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthStatusesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> accountId = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<int> month = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int?> openingBalPaise = const Value.absent(),
                Value<int?> closingBalPaise = const Value.absent(),
                Value<int> matched = const Value.absent(),
                Value<int> added = const Value.absent(),
                Value<int> removed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthStatusesCompanion(
                accountId: accountId,
                year: year,
                month: month,
                state: state,
                openingBalPaise: openingBalPaise,
                closingBalPaise: closingBalPaise,
                matched: matched,
                added: added,
                removed: removed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int accountId,
                required int year,
                required int month,
                Value<String> state = const Value.absent(),
                Value<int?> openingBalPaise = const Value.absent(),
                Value<int?> closingBalPaise = const Value.absent(),
                Value<int> matched = const Value.absent(),
                Value<int> added = const Value.absent(),
                Value<int> removed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthStatusesCompanion.insert(
                accountId: accountId,
                year: year,
                month: month,
                state: state,
                openingBalPaise: openingBalPaise,
                closingBalPaise: closingBalPaise,
                matched: matched,
                added: added,
                removed: removed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthStatusesTable, MonthStatusRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MonthStatusesTable,
                    MonthStatusRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MonthStatusesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthStatusesTable,
      MonthStatusRow,
      $$MonthStatusesTableFilterComposer,
      $$MonthStatusesTableOrderingComposer,
      $$MonthStatusesTableAnnotationComposer,
      $$MonthStatusesTableCreateCompanionBuilder,
      $$MonthStatusesTableUpdateCompanionBuilder,
      (
        MonthStatusRow,
        BaseReferences<_$AppDatabase, $MonthStatusesTable, MonthStatusRow>,
      ),
      MonthStatusRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          SettingRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, SettingRow>(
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

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      SettingRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RawEventsTableTableManager get rawEvents =>
      $$RawEventsTableTableManager(_db, _db.rawEvents);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$TxnsTableTableManager get txns => $$TxnsTableTableManager(_db, _db.txns);
  $$MonthStatusesTableTableManager get monthStatuses =>
      $$MonthStatusesTableTableManager(_db, _db.monthStatuses);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
