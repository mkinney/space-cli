import 'dart:convert';

import 'package:args/command_runner.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';
import '../formatting/html_stripper.dart';
import '../models/card.dart';

class ExportCommand extends Command<void> {
  ExportCommand(this.db) {
    argParser.addOption(
      'format',
      abbr: 'f',
      help: 'Export format.',
      allowed: ['json', 'csv'],
      defaultsTo: 'json',
    );
  }

  final SpaceDatabase db;

  @override
  String get name => 'export';

  @override
  String get description => 'Export a deck as JSON or CSV.';

  @override
  String get invocation =>
      'space export <deck-id> [--format json|csv]';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException(
        'Please provide a deck ID. '
        'Run "space decks" to list.',
      );
    }

    final deckId = _resolveDeckId(args.first);
    final deckRow =
        db.queryOne(Queries.deckById, [deckId]);
    if (deckRow == null) {
      print(
        red(
          "Deck '${args.first}' not found. "
          "Run 'space decks' to list available decks.",
        ),
      );
      return;
    }

    final rows = db.query(Queries.cardsForDeck, [deckId]);
    final format = argResults!['format'] as String;

    if (format == 'csv') {
      _exportCsv(rows);
    } else {
      _exportJson(deckRow, rows);
    }
  }

  void _exportJson(
    Map<String, dynamic> deckRow,
    List<Map<String, dynamic>> rows,
  ) {
    final cards = rows.map((row) {
      final card = SpaceCard.fromRow(row);
      return {
        'id': card.id,
        'front': card.front,
        'back': card.back,
        'position': card.position,
      };
    }).toList();

    final output = {
      'deck': {
        'id': deckRow['id'],
        'name': deckRow['name'],
        'description': deckRow['description'],
        'frontLanguage': deckRow['frontLanguage'],
        'backLanguage': deckRow['backLanguage'],
      },
      'cards': cards,
    };

    print(const JsonEncoder.withIndent('  ').convert(output));
  }

  void _exportCsv(List<Map<String, dynamic>> rows) {
    print('front,back');
    for (final row in rows) {
      final front = _escapeCsv(
        stripHtml(row['front'] as String? ?? ''),
      );
      final back = _escapeCsv(
        stripHtml(row['back'] as String? ?? ''),
      );
      print('$front,$back');
    }
  }

  String _escapeCsv(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  String _resolveDeckId(String partial) {
    if (partial.length >= 36) {
      return partial;
    }

    final matches = db.query(
      'SELECT id FROM "Deck" '
      'WHERE id LIKE ? AND deletedAt IS NULL',
      ['$partial%'],
    );

    if (matches.length == 1) {
      return matches.first['id'] as String;
    }
    return partial;
  }
}
