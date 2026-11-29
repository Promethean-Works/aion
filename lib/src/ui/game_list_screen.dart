import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/library.dart';

class GameListScreen extends ConsumerWidget {
  const GameListScreen({super.key, required this.systemId});

  final String systemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider(systemId));
    return Scaffold(
      appBar: AppBar(title: Text(systemId.toUpperCase())),
      body: ListView(
        children: [
          for (final g in games)
            ListTile(
              title: Text(g.title),
              onTap: () {}, // TODO: launch via emulator intent
            ),
        ],
      ),
    );
  }
}
