import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../utils/platform_paths.dart';

/// Read-only SQLite connection to the local Space database.
abstract class SpaceDatabase {
  /// Opens the Space database in read-only mode.
  ///
  /// If [dbPath] is provided, it overrides the default platform path.
  /// Throws [SpaceDbException] if the database cannot be opened.
  static SpaceDatabase open({String? dbPath}) {
    final path = dbPath ?? getDefaultDbPath();

    if (!File(path).existsSync()) {
      throw SpaceDbException(
        'Database not found at $path. Is the Space app installed?',
      );
    }

    try {
      final db = sqlite3.open(path, mode: OpenMode.readOnly);

      // Validate that PowerSync tables exist
      final result = db.select(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name='ps_data__Deck'",
      );
      if (result.isEmpty) {
        db.dispose();
        throw SpaceDbException(
          'Database at $path does not contain Space data. '
          'Has the app been synced at least once?',
        );
      }

      return _SqliteSpaceDatabase(db);
    } on SqliteException catch (e) {
      if (e.message.contains('locked') || e.message.contains('busy')) {
        throw SpaceDbException(
          'Database is locked. Close the Space app or try again.',
        );
      }
      rethrow;
    }
  }

  /// Executes a SELECT query and returns rows as maps.
  List<Map<String, dynamic>> query(String sql, [List<Object?> params = const []]);

  /// Executes a SELECT query and returns the first row, or null.
  Map<String, dynamic>? queryOne(String sql, [List<Object?> params = const []]);

  void dispose();
}

class _SqliteSpaceDatabase implements SpaceDatabase {
  _SqliteSpaceDatabase(this._db);

  final Database _db;

  @override
  List<Map<String, dynamic>> query(String sql, [List<Object?> params = const []]) {
    final result = _db.select(sql, params);
    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  @override
  Map<String, dynamic>? queryOne(String sql, [List<Object?> params = const []]) {
    final rows = query(sql, params);
    return rows.isEmpty ? null : rows.first;
  }

  @override
  void dispose() => _db.dispose();
}

class SpaceDbException implements Exception {
  SpaceDbException(this.message);
  final String message;

  @override
  String toString() => message;
}
