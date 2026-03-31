import 'package:args/command_runner.dart';

import '../../db/database.dart';
import '../../db/queries.dart';
import '../../formatting/colors.dart';
import '../../formatting/html_stripper.dart';
import '../../formatting/table_printer.dart';
import '../../models/card.dart';

class CardSearchCommand extends Command<void> {
  CardSearchCommand(this.db);

  final SpaceDatabase db;

  @override
  String get name => 'search';

  @override
  String get description => 'Search across all cards (front + back).';

  @override
  String get invocation => 'space card search <query>';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException('Please provide a search query.');
    }

    final query = args.join(' ');
    final pattern = '%$query%';
    final rows = db.query(Queries.searchCards, [pattern, pattern]);

    if (rows.isEmpty) {
      print("No cards matching '$query'.");
      return;
    }

    final tableRows = <List<String>>[];

    for (final row in rows) {
      final card = SpaceCard.fromRow(row);
      final front = stripHtml(card.front);
      final deckName = stripHtml(row['deckName'] as String? ?? '');

      tableRows.add([
        card.id.substring(0, 8),
        deckName,
        front,
      ]);
    }

    print('');
    printTable(
      headers: ['ID', 'Deck', 'Front'],
      rows: tableRows,
    );
    print('');
    print(dim('${rows.length} result(s) for "$query"'));
  }
}
