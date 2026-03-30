import 'dart:convert';

import 'package:args/command_runner.dart';
import 'package:uuid/uuid.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';
import '../formatting/html_stripper.dart';

class AddCardCommand extends Command<void> {
  AddCardCommand(this.db) {
    argParser
      ..addOption(
        'front',
        abbr: 'f',
        help: 'Card front text.',
        mandatory: true,
      )
      ..addOption(
        'back',
        abbr: 'b',
        help: 'Card back text.',
        mandatory: true,
      )
      ..addOption(
        'group',
        abbr: 'g',
        help: 'Group ID to add the card to.',
      );
  }

  final SpaceDatabase db;

  @override
  String get name => 'card';

  @override
  String get description => 'Create a new card in a deck.';

  @override
  String get invocation =>
      'space add card <deck-id> --front "..." --back "..."';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException(
        'Please provide a deck ID. Run "space decks" to list decks.',
      );
    }

    final deckId = _resolveDeckId(args.first);
    final deckRow = db.queryOne(Queries.deckById, [deckId]);
    if (deckRow == null) {
      print(
        red(
          "Deck '${args.first}' not found. "
          "Run 'space decks' to list available decks.",
        ),
      );
      return;
    }

    final front = argResults!.option('front')!;
    final back = argResults!.option('back')!;
    final groupPartial = argResults!.option('group');

    String? groupId;
    if (groupPartial != null) {
      groupId = _resolveGroupId(groupPartial, deckId);
      final groupRow = db.queryOne(
        'SELECT id FROM "CardGroup" WHERE id = ? AND deckId = ?',
        [groupId, deckId],
      );
      if (groupRow == null) {
        print(
          red(
            "Group '$groupPartial' not found in this deck.",
          ),
        );
        return;
      }
    }

    final cardId = const Uuid().v4();
    final now = DateTime.now().toUtc().toIso8601String();

    // Get next position in deck
    final posRow = db.queryOne(Queries.nextCardPosition, [deckId]);
    final position = (posRow?['nextPosition'] as int?) ?? 0;

    final cardData = {
      'front': front,
      'back': back,
      'position': position,
      'mirrorCardId': null,
      'deckId': deckId,
      'groupId': groupId,
      'createdAt': now,
      'updatedAt': now,
      'deletedAt': null,
    };

    db.transaction(() {
      // Allocate a transaction ID
      final txRow = db.queryOne(Queries.getNextTxId);
      final txId = txRow?['next_tx - 1'] as int?;

      db
        // Write to ps_data__Card
        ..execute(
          Queries.insertCardData,
          [cardId, jsonEncode(cardData)],
        )
        // Write CRUD entry for PowerSync sync
        ..execute(Queries.insertCrudEntry, [
          jsonEncode({
            'op': 'PUT',
            'type': 'Card',
            'id': cardId,
            'data': cardData,
          }),
          txId,
        ]);
    });

    final deckName = stripHtml(deckRow['name'] as String? ?? 'Deck');
    print(green('Card created in "$deckName"'));
    print('ID: ${cardId.substring(0, 8)} ($cardId)');
  }

  String _resolveGroupId(String partial, String deckId) {
    if (partial.length >= 36) {
      return partial;
    }

    final matches = db.query(
      Queries.resolveGroupId,
      ['$partial%', deckId],
    );

    if (matches.length == 1) {
      return matches.first['id'] as String;
    }
    return partial;
  }

  String _resolveDeckId(String partial) {
    if (partial.length >= 36) {
      return partial;
    }

    final matches = db.query(
      'SELECT id FROM "Deck" WHERE id LIKE ? AND deletedAt IS NULL',
      ['$partial%'],
    );

    if (matches.length == 1) {
      return matches.first['id'] as String;
    }
    return partial;
  }
}
