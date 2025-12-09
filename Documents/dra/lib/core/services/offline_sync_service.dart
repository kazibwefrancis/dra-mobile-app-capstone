import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import 'network_service.dart';

class OutboxAction {
  final String id;
  final String type; // 'create_donation', 'update_pickup', etc.
  final String endpoint;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;

  OutboxAction({
    required this.id,
    required this.type,
    required this.endpoint,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'endpoint': endpoint,
      'payload': jsonEncode(payload),
      'created_at': createdAt.toIso8601String(),
      'retry_count': retryCount,
    };
  }

  factory OutboxAction.fromMap(Map<String, dynamic> map) {
    return OutboxAction(
      id: map['id'] as String,
      type: map['type'] as String,
      endpoint: map['endpoint'] as String,
      payload: jsonDecode(map['payload'] as String) as Map<String, dynamic>,
      createdAt: DateTime.parse(map['created_at'] as String),
      retryCount: map['retry_count'] as int,
    );
  }
}

class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  final NetworkService _networkService = NetworkService();
  final _uuid = const Uuid();
  Database? _database;

  Future<void> initialize() async {
    // sqflite is not supported on web; skip DB setup
    if (kIsWeb) {
      _database = null;
    } else {
      final databasePath = await getDatabasesPath();
      final path = join(databasePath, 'outbox.db');

      _database = await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE outbox(
              id TEXT PRIMARY KEY,
              type TEXT NOT NULL,
              endpoint TEXT NOT NULL,
              payload TEXT NOT NULL,
              created_at TEXT NOT NULL,
              retry_count INTEGER DEFAULT 0
            )
          ''');
        },
      );
    }

    // Listen for network changes
    _networkService.connectionStream.listen((isConnected) {
      if (isConnected) {
        syncPendingActions();
      }
    });
  }

  Future<String> queueAction({
    required String type,
    required String endpoint,
    required Map<String, dynamic> payload,
  }) async {
    if (_database == null) {
      // On web or before DB init, just generate an id and skip persistence
      return _uuid.v4();
    }

    final action = OutboxAction(
      id: _uuid.v4(),
      type: type,
      endpoint: endpoint,
      payload: payload,
      createdAt: DateTime.now(),
    );

    await _database!.insert('outbox', action.toMap());
    
    // Try immediate sync if online
    if (_networkService.isConnected) {
      syncPendingActions();
    }

    return action.id;
  }

  Future<void> syncPendingActions() async {
    if (_database == null) return;
    if (!_networkService.isConnected) return;

    final maps = await _database!.query('outbox', orderBy: 'created_at ASC');
    final actions = maps.map((map) => OutboxAction.fromMap(map)).toList();

    for (final action in actions) {
      try {
        // Execute action (implement based on type)
        await _executeAction(action);
        
        // Remove from outbox on success
        await _database!.delete(
          'outbox',
          where: 'id = ?',
          whereArgs: [action.id],
        );
      } catch (e) {
        // Update retry count
        await _database!.update(
          'outbox',
          {'retry_count': action.retryCount + 1},
          where: 'id = ?',
          whereArgs: [action.id],
        );
      }
    }
  }

  Future<void> _executeAction(OutboxAction action) async {
    // This will be implemented based on action type
    // For now, just a placeholder
    throw UnimplementedError('Action execution not yet implemented');
  }

  Future<int> getPendingCount() async {
    if (_database == null) return 0;
    final result = await _database!.rawQuery('SELECT COUNT(*) FROM outbox');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> clearOutbox() async {
    if (_database == null) return;
    await _database!.delete('outbox');
  }
}
