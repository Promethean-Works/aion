import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

// Placeholder data until ROM scanning + gamelist parsing exist.
const _systems = [
  GameSystem(
    id: 'nes',
    name: 'NES',
    fullName: 'Nintendo Entertainment System',
    extensions: ['.nes', '.zip'],
  ),
  GameSystem(
    id: 'snes',
    name: 'SNES',
    fullName: 'Super Nintendo',
    extensions: ['.sfc', '.smc', '.zip'],
  ),
  GameSystem(
    id: 'gba',
    name: 'GBA',
    fullName: 'Game Boy Advance',
    extensions: ['.gba', '.zip'],
  ),
  GameSystem(
    id: 'psx',
    name: 'PSX',
    fullName: 'Sony PlayStation',
    extensions: ['.cue', '.chd'],
  ),
];

final systemsProvider = Provider<List<GameSystem>>((_) => _systems);

final gamesProvider = Provider.family<List<Game>, String>(
  (ref, systemId) => [
    for (final t in ['Sample Game A', 'Sample Game B', 'Sample Game C'])
      Game(systemId: systemId, path: '/roms/$systemId/$t', title: t),
  ],
);
