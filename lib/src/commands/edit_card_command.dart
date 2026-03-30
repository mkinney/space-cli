import 'dart:convert';

import 'package:args/command_runner.dart';

import '../db/database.dart';
import '../db/queries.dart';
import '../formatting/colors.dart';

class EditCardCommand extends Command<void> {
  EditCardCommand(this.db) {
    argParser
      ..addOption('front', abbr: 'f', help: 'New front text.')
      ..addOption('back', abbr: 'b', help: 'New back text.')
      ..addOption(
        'position',
        abbr: 'p',
        help: 'New position (0-based).',
      );
  }

  final SpaceDatabase db;

  @override
  String get name => 'card';

  @override
  String get description =>
      "Edit a card's front, back, or position.";

  @override
  String get invocation =>
      'space edit card <card-id> '
      '[--front "..."] [--back "..."] [--position N]';

  @override
  void run() {
    final args = argResults!.rest;
    if (args.isEmpty) {
      usageException('Please provide a card ID.');
    }

    final front = argResults!.option('front');
    final back = argResults!.option('back');
    final posStr = argResults!.option('position');

    if (front == null && back == null && posStr == null) {
      usageException(
        'Provide at least one of '
        '--front, --back, or --position.',
      );
    }

    final cardId = _resolveCardId(args.first);

    // Read existing raw data
    final rawRow = db.queryOne(Queries.cardRawData, [cardId]);
    if (rawRow == null) {
      print(red("Card '${args.first}' not found."));
      return;
    }

    final existingData = jsonDecode(rawRow['data'] as String)
        as Map<String, dynamic>;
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
    print(green('Card updated: ${parts.join(', ')}'));
    print('ID: ${cardId.substring(0, 8)}');
  }

  String _resolveCardId(String partial) {
    if (partial.length >= 36) {
      return partial;
    }

    final matches =
        db.query(Queries.resolveCardId, ['$partial%']);
    if (matches.length == 1) {
      return matches.first['id'] as String;
    }
    if (matches.length > 1) {
      print(
        red(
          "Ambiguous card ID '$partial' — "
          'matches ${matches.length} cards. '
          'Provide more characters.',
        ),
      );
    }
    return partial;
  }
}
