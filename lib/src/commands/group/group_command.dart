import 'package:args/command_runner.dart';

import '../../db/database.dart';
import 'group_cards_command.dart';
import 'group_create_command.dart';
import 'group_delete_command.dart';
import 'group_edit_command.dart';
import 'group_move_cards_command.dart';
import 'group_show_command.dart';

class GroupCommand extends Command<void> {
  GroupCommand(SpaceDatabase readDb, SpaceDatabase writeDb) {
    addSubcommand(GroupShowCommand(readDb));
    addSubcommand(GroupCreateCommand(writeDb));
    addSubcommand(GroupEditCommand(writeDb));
    addSubcommand(GroupDeleteCommand(writeDb));
    addSubcommand(GroupCardsCommand(readDb));
    addSubcommand(GroupMoveCardsCommand(writeDb));
  }

  @override
  String get name => 'group';

  @override
  String get description => 'Manage groups.';
}
