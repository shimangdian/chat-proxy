import 'package:chat_proxy/features/logs/domain/request_log_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

final requestLogStoreProvider = Provider<RequestLogStore>((ref) {
  return RequestLogStore();
});

class RequestLogStore {
  RequestLogStore({Future<Database> Function()? openDatabaseFactory})
    : _openDatabaseFactory = openDatabaseFactory;

  final Future<Database> Function()? _openDatabaseFactory;
  Future<Database>? _databaseFuture;

  Future<void> insert(RequestLogDraft draft) async {
    final database = await _database();
    await database.insert('request_logs', draft.toMap());
  }

  Future<List<RequestLogEntry>> listLogs({int limit = 200}) async {
    final database = await _database();
    final rows = await database.query(
      'request_logs',
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(RequestLogEntry.fromMap).toList();
  }

  Future<void> clear() async {
    final database = await _database();
    await database.delete('request_logs');
  }

  Future<Database> _database() {
    return _databaseFuture ??= _openDatabaseFactory?.call() ?? _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    final databasePath = p.join(databasesPath, 'chat_proxy_request_logs.db');
    return openDatabase(
      databasePath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE request_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at INTEGER NOT NULL,
            endpoint_name TEXT NOT NULL,
            method TEXT NOT NULL,
            url TEXT NOT NULL,
            request_headers TEXT NOT NULL,
            request_body TEXT NOT NULL,
            response_status_code INTEGER,
            response_headers TEXT,
            response_body TEXT,
            error_message TEXT,
            duration_ms INTEGER NOT NULL DEFAULT 0,
            transport TEXT NOT NULL DEFAULT 'http'
          )
        ''');
      },
    );
  }
}
