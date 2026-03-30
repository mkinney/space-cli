import 'package:args/command_runner.dart';

import '../db/database.dart';
import 'add_card_command.dart';
import 'add_deck_command.dart';
import 'add_group_command.dart';

class AddCommand extends Command<void> {
  AddCommand(SpaceDatabase db) {
    addSubcommand(AddDeckCommand(db));
    addSubcommand(AddCardCommand(db));
    addSubcommand(AddGroupCommand(db));
  }

  @override
  String get name => 'add';

  @override
  String get description => 'Create decks, cards, and groups.';
}
