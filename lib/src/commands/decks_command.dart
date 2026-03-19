import 'package:args/command_runner.dart';
import 'package:intl/intl.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';
import '../formatting/html_stripper.dart';
import '../formatting/table_printer.dart';
import '../models/deck.dart';

class DecksCommand extends Command<void> {
  DecksCommand(this.db);

  final SpaceDatabase db;

  @override
  String get name => 'decks';

  @override
  String get description => 'List all decks with card counts and due status.';

  @override
  void run() {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = db.query(Queries.allDecks, [now]);

    if (rows.isEmpty) {
      print('No decks found.');
      return;
    }

    final dateFormat = DateFormat('yyyy-MM-dd');
    final tableRows = <List<String>>[];

    for (final row in rows) {
      final deck = Deck.fromRow(row);
      final actualCount = row['actualCardCount'] as int? ?? 0;
      final dueCount = row['dueCount'] as int? ?? 0;

      final dueStr = dueCount > 0 ? yellow('$dueCount due') : green('0 due');
      final nameStr = stripHtml(deck.name);

      tableRows.add([
        deck.id.substring(0, 8),
        nameStr,
        '$actualCount',
        dueStr,
        dateFormat.format(deck.createdAt),
      ]);
    }

    print('');
    printTable(
      headers: ['ID', 'Name', 'Cards', 'Due', 'Created'],
      rows: tableRows,
      rightAlign: [false, false, true, false, false],
    );
    print('');
    print(dim('${rows.length} deck(s) total'));
  }
}
