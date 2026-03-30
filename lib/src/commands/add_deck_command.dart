import 'dart:convert';
import 'dart:math';

import 'package:args/command_runner.dart';
import 'package:uuid/uuid.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';

/// Space-themed default cover images from Unsplash (same as frontend).
const _defaultCoverImageUrls = [
  'https://images.unsplash.com/photo-1464802686167-b939a6910659?w=1080&fit=max',
  'https://images.unsplash.com/photo-1462332420958-a05d1e002413?w=1080&fit=max',
  'https://images.unsplash.com/photo-1606125784258-570fc63c22c1?w=1080&fit=max',
  'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1080&fit=max',
  'https://images.unsplash.com/photo-1515705576963-95cad62945b6?w=1080&fit=max',
  'https://images.unsplash.com/photo-1610296669228-602fa827fc1f?w=1080&fit=max',
  'https://images.unsplash.com/photo-1608178398319-48f814d0750c?w=1080&fit=max',
  'https://images.unsplash.com/photo-1543722530-d2c3201371e7?w=1080&fit=max',
  'https://images.unsplash.com/photo-1484589065579-248aad0d8b13?w=1080&fit=max',
  'https://images.unsplash.com/photo-1446776811953-b23d57bd21aa?w=1080&fit=max',
];

class AddDeckCommand extends Command<void> {
  AddDeckCommand(this.db) {
    argParser
      ..addOption(
        'description',
        abbr: 'd',
        help: 'Deck description.',
      )
      ..addOption(
        'front-language',
        help: 'Front language code (e.g. en, de).',
      )
      ..addOption(
        'back-language',
        help: 'Back language code (e.g. en, de).',
      );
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

    const uuid = Uuid();
    final deckId = uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    // Reuse existing DeckMember ID if one exists,
    // to avoid duplicates
    final existingMember =
        db.queryOne(Queries.existingDeckMember, [deckId, userId]);
    final memberId =
        (existingMember?['id'] as String?) ?? uuid.v4();

    // Get next position for DeckMember
    final posRow =
        db.queryOne(Queries.nextDeckMemberPosition, [userId]);
    final position =
        (posRow?['nextPosition'] as int?) ?? 0;

    // Build JSON data for ps_data__* tables
    final coverUrl = _defaultCoverImageUrls[
        Random().nextInt(_defaultCoverImageUrls.length)];
    final deckData = {
      'name': deckName,
      'description': desc,
      'frontLanguage': frontLang,
      'backLanguage': backLang,
      'createMirrorCard': 0,
      'cardCount': 0,
      'coverImageId': null,
      'coverImageUrl': coverUrl,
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

      db
        // Write to ps_data__* tables
        ..execute(
          Queries.insertDeckData,
          [deckId, jsonEncode(deckData)],
        )
        ..execute(
          Queries.insertDeckMemberData,
          [memberId, jsonEncode(memberData)],
        )
        // Write CRUD entries for PowerSync sync
        ..execute(Queries.insertCrudEntry, [
          jsonEncode({
            'op': 'PUT',
            'type': 'Deck',
            'id': deckId,
            'data': deckData,
          }),
          txId,
        ])
        ..execute(Queries.insertCrudEntry, [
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
