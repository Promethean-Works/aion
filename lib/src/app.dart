import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'ui/game_list_screen.dart';
import 'ui/systems_screen.dart';

final _router = GoRouter(routes: [
  GoRoute(path: '/', builder: (_, __) => const SystemsScreen()),
  GoRoute(
    path: '/system/:id',
    builder: (_, s) => GameListScreen(systemId: s.pathParameters['id']!),
  ),
]);

class AionApp extends StatelessWidget {
  const AionApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Aion',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: Colors.deepPurple,
          useMaterial3: true,
        ),
        routerConfig: _router,
      );
}
