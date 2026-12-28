import 'package:flamingo/flamingo.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';

import 'model/user.dart';

/// Tap to change the name, and slide to delete.
class UserTile extends StatelessWidget {
  const UserTile({required this.index, required this.user, super.key});

  final int index;
  final User user;

  @override
  Widget build(BuildContext context) => Slidable(
    endActionPane: ActionPane(
      motion: const ScrollMotion(),
      children: [
        SlidableAction(
          onPressed: (_) => DocumentAccessor().delete(user),
          backgroundColor: Colors.redAccent,
          foregroundColor: Colors.white,
          icon: Icons.delete,
          label: 'Delete',
        ),
      ],
    ),
    child: ListTile(
      title: Text(user.id, maxLines: 1),
      subtitle: Text(
        '${index + 1} ${user.name} ${user.updatedAt?.toDate()}',
        maxLines: 1,
      ),
      onTap: () async {
        user.name = Helper.randomString();
        await DocumentAccessor().update(user);
      },
    ),
  );
}

/// Adds a user whose name is random.
class AddUserButton extends StatelessWidget {
  const AddUserButton({super.key});

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    onPressed: () async {
      final user = User()..name = Helper.randomString(length: 5);
      await DocumentAccessor().save(user);
    },
    tooltip: 'Add',
    child: const Icon(Icons.add),
  );
}
