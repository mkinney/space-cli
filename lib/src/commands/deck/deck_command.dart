import 'package:args/command_runner.dart';

import '../../db/database.dart';
import 'deck_cards_command.dart';
import 'deck_create_command.dart';
import 'deck_export_command.dart';
import 'deck_groups_command.dart';
import 'deck_list_command.dart';
import 'deck_show_command.dart';
import 'deck_stats_command.dart';

class DeckCommand extends Command<void> {
  DeckCommand(SpaceDatabase readDb, SpaceDatabase writeDb) {
    addSubcommand(DeckListCommand(readDb));
    addSubcommand(DeckShowCommand(readDb));
    addSubcommand(DeckCreateCommand(writeDb));
    addSubcommand(DeckCardsCommand(readDb));
    addSubcommand(DeckGroupsCommand(readDb));
    addSubcommand(DeckStatsCommand(readDb));
    addSubcommand(DeckExportCommand(readDb));
  }

  @override
  String get name => 'deck';

  @override
  String get description => 'Manage decks.';
}
