import 'dart:convert';

import 'package:args/command_runner.dart';
import 'package:uuid/uuid.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';

class AddDeckCommand extends Command<void> {
  AddDeckCommand(this.db) {
    argParser
      ..addOption('description', abbr: 'd', help: 'Deck description.')
      ..addOption('front-language', help: 'Front language code (e.g. en, de).')
      ..addOption('back-language', help: 'Back language code (e.g. en, de).');
  }

  final SpaceDatabase db;

  @override
  String get name => 'deck';

  @override
  String get description => 'Create a new deck.';

  @override
  String get invocation => 'space add deck <name>';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException('Please provide a deck name.');
    }

    final deckName = args.join(' ');
    final desc = argResults!.option('description') ?? '';
    final frontLang = argResults!.option('front-language');
    final backLang = argResults!.option('back-language');

    // Find current user
    final userRow = db.queryOne(Queries.currentUserId);
    if (userRow == null) {
      throw SpaceDbException(
        'No user found. Has the Space app been synced at least once?',
      );
    }
    final userId = userRow['userId'] as String;

    final uuid = const Uuid();
    final deckId = uuid.v4();
    final memberId = uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    // Get next position for DeckMember
    final posRow = db.queryOne(Queries.nextDeckMemberPosition, [userId]);
    final position = (posRow?['nextPosition'] as int?) ?? 0;

    // Build JSON data for ps_data__* tables
    final deckData = {
      'name': deckName,
      'description': desc,
      'frontLanguage': frontLang,
      'backLanguage': backLang,
      'createMirrorCard': 0,
      'cardCount': 0,
      'coverImageId': null,
      'coverImageUrl': null,
      'createdAt': now,
      'updatedAt': now,
      'deletedAt': null,
    };

    final memberData = {
      'userId': userId,
      'deckId': deckId,
      'roleId': 'OWNER',
      'firstName': null,
      'lastName': null,
      'profileImageUrl': null,
      'isActive': 1,
      'position': position,
      'deletedAt': null,
    };

    db.transaction(() {
      // Allocate a transaction ID so both ops sync together
      final txRow = db.queryOne(Queries.getNextTxId);
      final txId = txRow?['next_tx - 1'] as int?;

      // Write to ps_data__* tables
      db.execute(Queries.insertDeckData, [deckId, jsonEncode(deckData)]);
      db.execute(
        Queries.insertDeckMemberData,
        [memberId, jsonEncode(memberData)],
      );

      // Write CRUD entries for PowerSync sync
      db.execute(Queries.insertCrudEntry, [
        jsonEncode({
          'op': 'PUT',
          'type': 'Deck',
          'id': deckId,
          'data': deckData,
        }),
        txId,
      ]);
      db.execute(Queries.insertCrudEntry, [
        jsonEncode({
          'op': 'PUT',
          'type': 'DeckMember',
          'id': memberId,
          'data': memberData,
        }),
        txId,
      ]);
    });

    print(green('Deck created: $deckName'));
    print('ID: ${deckId.substring(0, 8)} ($deckId)');
  }
}
