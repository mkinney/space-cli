import 'dart:io';

import 'package:args/command_runner.dart';

import 'package:space_cli/src/commands/add_command.dart';
import 'package:space_cli/src/commands/card_command.dart';
import 'package:space_cli/src/commands/cards_command.dart';
import 'package:space_cli/src/commands/decks_command.dart';
import 'package:space_cli/src/commands/edit_command.dart';
import 'package:space_cli/src/commands/export_command.dart';
import 'package:space_cli/src/commands/reorder_command.dart';
import 'package:space_cli/src/commands/search_command.dart';
import 'package:space_cli/src/commands/stats_command.dart';
import 'package:space_cli/src/db/database.dart';
import 'package:space_cli/src/formatting/colors.dart';

Future<void> main(List<String> arguments) async {
  // Parse global options before command dispatch
  String? dbPath;
  final filteredArgs = <String>[];

  for (var i = 0; i < arguments.length; i++) {
    if (arguments[i] == '--db-path' && i + 1 < arguments.length) {
      dbPath = arguments[i + 1];
      i++; // skip value
    } else if (arguments[i].startsWith('--db-path=')) {
      dbPath = arguments[i].substring('--db-path='.length);
    } else if (arguments[i] == '--no-color') {
      setColorEnabled(false);
    } else if (arguments[i] == '--version') {
      print('space-cli 0.1.0');
      exit(0);
    } else {
      filteredArgs.add(arguments[i]);
    }
  }

  // Use lazy database opening so --help works without a database
  final readDb = _LazyDatabase(dbPath, readOnly: true);
  final writeDb = _LazyDatabase(dbPath, readOnly: false);

  final runner = CommandRunner<void>(
    'space',
    'CLI for Space flashcard data.\n\n'
        'Global options:\n'
        '  --db-path <path>  Override database path\n'
        '  --no-color        Disable colored output\n'
        '  --version         Show version',
  )
    ..addCommand(DecksCommand(readDb))
    ..addCommand(CardsCommand(readDb))
    ..addCommand(CardCommand(readDb))
    ..addCommand(SearchCommand(readDb))
    ..addCommand(StatsCommand(readDb))
    ..addCommand(ExportCommand(readDb))
    ..addCommand(AddCommand(writeDb))
    ..addCommand(EditCommand(writeDb))
    ..addCommand(ReorderCommand(writeDb));

  try {
    await runner.run(filteredArgs);
  } on UsageException catch (e) {
    stderr.writeln(red(e.message));
    stderr.writeln('');
    stderr.writeln(e.usage);
    exit(64);
  } on SpaceDbException catch (e) {
    stderr.writeln(red('Error: $e'));
    exit(1);
  } finally {
    readDb.disposeIfOpen();
    writeDb.disposeIfOpen();
  }
}

/// Wraps [SpaceDatabase] with lazy initialization so help/version
/// commands work without requiring the database to exist.
class _LazyDatabase implements SpaceDatabase {
  _LazyDatabase(this._dbPath, {this.readOnly = true});

  final String? _dbPath;
  final bool readOnly;
  SpaceDatabase? _inner;

  SpaceDatabase get _db =>
      _inner ??= SpaceDatabase.open(dbPath: _dbPath, readOnly: readOnly);

  @override
  List<Map<String, dynamic>> query(
    String sql, [
    List<Object?> params = const [],
  ]) =>
      _db.query(sql, params);

  @override
  Map<String, dynamic>? queryOne(
    String sql, [
    List<Object?> params = const [],
  ]) =>
      _db.queryOne(sql, params);

  @override
  void execute(String sql, [List<Object?> params = const []]) =>
      _db.execute(sql, params);

  @override
  void transaction(void Function() body) => _db.transaction(body);

  @override
  void dispose() => _db.dispose();

  void disposeIfOpen() => _inner?.dispose();
}
