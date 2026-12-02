import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/providers/app_providers.dart';
import 'package:aion_launcher/screens/scraper_screen.dart';
import 'package:aion_launcher/services/metadata_scraper_service.dart';

import 'test_support.dart';

class _PendingScraper extends MetadataScraperService {
  final List<Game> applied = [];
  final Completer<List<ScrapeCandidate>> pending = Completer();
  int searches = 0;

  @override
  Future<List<ScrapeCandidate>> searchCandidates({
    required String gameTitle,
    required String systemId,
    String? apiKey,
  }) async {
    searches++;
    return pending.future;
  }

  @override
  Future<void> applyCandidateToGame({
    required Game game,
    required ScrapeCandidate candidate,
    required AppDatabase database,
  }) async {
    applied.add(game);
  }
}

void main() {
  setUpAll(loadTestConfig);

  testWidgets('scrape continues after navigating away from the screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final scraper = _PendingScraper();
    final overrides = [
      ...testOverrides(games: [testGames[0], testGames[1]]),
      scraperServiceProvider.overrideWithValue(scraper),
    ];
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ScraperScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await tester.pump();
    expect(scraper.searches, 1);

    // Navigate away: the root ProviderScope (container) is unchanged.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: Center(child: Text('Other screen'))),
        ),
      ),
    );

    // The in-flight search completes while the scraper screen is gone.
    scraper.pending.complete(const [
      ScrapeCandidate(
        title: 'Shadow of the Colossus',
        releaseYear: '2005',
        developer: 'Team Ico',
        synopsis: 'A man battles sixteen giants.',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(scraper.applied, [testGames[0], testGames[1]]);
  });
}
