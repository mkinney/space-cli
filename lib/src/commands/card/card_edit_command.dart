import 'dart:convert';

import 'package:args/command_runner.dart';

import '../../db/database.dart';
import '../../db/queries.dart';
import '../../formatting/colors.dart';
import '../../utils/id_resolver.dart';

class CardEditCommand extends Command<void> {
  CardEditCommand(this.db) {
    argParser
      ..addOption('front', abbr: 'f', help: 'New front text.')
      ..addOption('back', abbr: 'b', help: 'New back text.')
      ..addOption(
        'position',
        abbr: 'p',
        help: 'New position (0-based).',
      )
      ..addOption(
        'group',
        abbr: 'g',
        help: 'Group ID to move the card to.',
      );
  }

  final SpaceDatabase db;

  @override
  String get name => 'edit';

  @override
  String get description => "Edit a card's front, back, position, or group.";

  @override
  String get invocation => 'space card edit <card-id> '
      '[--front "..."] [--back "..."] [--position N] [--group ID]';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException('Please provide a card ID.');
    }

    final front = argResults!.option('front');
    final back = argResults!.option('back');
    final posStr = argResults!.option('position');
    final groupPartial = argResults!.option('group');

    if (front == null &&
        back == null &&
        posStr == null &&
        groupPartial == null) {
      usageException(
        'Provide at least one of '
        '--front, --back, --position, or --group.',
      );
    }

    final cardId = resolveCardId(db, args.first);

    // Read existing raw data
    final rawRow = db.queryOne(Queries.cardRawData, [cardId]);
    if (rawRow == null) {
      print(red("Card '${args.first}' not found."));
      return;
    }

    final existingData =
        jsonDecode(rawRow['data'] as String) as Map<String, dynamic>;
    final now = DateTime.now().toUtc().toIso8601String();

    // Build only the changed fields
    final changedFields = <String, dynamic>{
      'updatedAt': now,
    };
    if (front != null) {
      changedFields['front'] = front;
    }
    if (back != null) {
      changedFields['back'] = back;
    }
    if (posStr != null) {
      final pos = int.tryParse(posStr);
      if (pos == null || pos < 0) {
        usageException(
          'Position must be a non-negative integer.',
        );
      }
      changedFields['position'] = pos;
    }
    if (groupPartial != null) {
      final deckId = existingData['deckId'] as String;
      final groupId = resolveGroupId(db, groupPartial, deckId);
      changedFields['groupId'] = groupId;
    }

    // Merge into existing data
    final updatedData = {...existingData, ...changedFields};

    db.transaction(() {
      final txRow = db.queryOne(Queries.getNextTxId);
      final txId = txRow?['next_tx - 1'] as int?;

      db
        ..execute(
          Queries.updateCardData,
          [jsonEncode(updatedData), cardId],
        )
        ..execute(Queries.insertCrudEntry, [
          jsonEncode({
            'op': 'PATCH',
            'type': 'Card',
            'id': cardId,
            'data': changedFields,
          }),
          txId,
        ]);
    });

    final parts = <String>[];
    if (front != null) {
      parts.add('front');
    }
    if (back != null) {
      parts.add('back');
    }
    if (posStr != null) {
      parts.add('position → $posStr');
    }
    if (groupPartial != null) {
      parts.add('group');
    }
    print(green('Card updated: ${parts.join(', ')}'));
    print('ID: ${cardId.substring(0, 8)}');
  }
}
