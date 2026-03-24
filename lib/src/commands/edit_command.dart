import 'package:args/command_runner.dart';

import '../db/database.dart';
import 'edit_card_command.dart';

class EditCommand extends Command<void> {
  EditCommand(SpaceDatabase db) {
    addSubcommand(EditCardCommand(db));
  }

  @override
  String get name => 'edit';

  @override
  String get description => 'Edit cards or decks.';
}
