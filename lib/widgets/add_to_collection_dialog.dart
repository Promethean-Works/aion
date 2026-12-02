import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';
import 'gamepad_focus_card.dart';

/// Asks for a name with an on-screen keyboard / hardware keyboard. Returns null if cancelled.
Future<String?> promptForText(
  BuildContext context,
  String title, {
  String initial = '',
  String hint = '',
}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim()),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

Future<void> showAddToCollectionDialog(
  BuildContext context,
  WidgetRef ref,
  Game game,
) async {
  final db = ref.read(databaseProvider);
  await showDialog<void>(
    context: context,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final cols =
            ref.watch(collectionsStreamProvider).value ?? const <Collection>[];
        final members =
            ref.watch(collectionMembersProvider).value ??
            const <int, Set<int>>{};
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.gameButtonB): () =>
                Navigator.pop(ctx),
          },
          child: AlertDialog(
            title: Text('Add "${game.title}" to…'),
            content: SizedBox(
              width: 420,
              height: 320,
              child: ListView(
                children: [
                  for (var i = 0; i < cols.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GamepadFocusCard(
                        autofocus: i == 0,
                        onActivate: () {
                          final isIn =
                              members[cols[i].id]?.contains(game.id) ?? false;
                          db.setGameInCollection(cols[i].id, game.id, !isIn);
                        },
                        child: ListTile(
                          title: Text(cols[i].name),
                          trailing: Icon(
                            (members[cols[i].id]?.contains(game.id) ?? false)
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                          ),
                        ),
                      ),
                    ),
                  GamepadFocusCard(
                    autofocus: cols.isEmpty,
                    onActivate: () async {
                      final name = await promptForText(
                        ctx,
                        'New collection name',
                      );
                      if (name != null && name.isNotEmpty) {
                        final id = await db.createCollection(name);
                        await db.setGameInCollection(id, game.id, true);
                      }
                    },
                    child: const ListTile(
                      leading: Icon(Icons.add),
                      title: Text('New collection…'),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
