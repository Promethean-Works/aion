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
  final List<String> searched = [];

  @override
  Future<List<ScrapeCandidate>> searchCandidates({
    required String gameTitle,
    required String systemId,
    String? apiKey,
  }) async {
    searched.add(gameTitle);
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

  testWidgets('touch Start and Stop control an in-flight scrape', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final scraper = _PendingScraper();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(games: [testGames[0], testGames[1]]),
          scraperServiceProvider.overrideWithValue(scraper),
        ],
        child: const MaterialApp(home: ScraperScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final start = find.widgetWithText(FilledButton, 'Start');
    expect(start, findsOneWidget);
    expect(tester.getSize(start).height, greaterThanOrEqualTo(48));

    await tester.tap(start);
    await tester.pump();
    expect(scraper.searched, [testGames[0].title]);

    final stop = find.widgetWithText(FilledButton, 'Stop');
    expect(stop, findsOneWidget);
    expect(tester.getSize(stop).height, greaterThanOrEqualTo(48));
    await tester.tap(stop);
    await tester.pump();
    expect(find.text('Stopping after this item...'), findsOneWidget);

    scraper.pending.complete(const []);
    await tester.pumpAndSettle();

    expect(scraper.searched, [testGames[0].title]);
    expect(scraper.applied, isEmpty);
    expect(find.widgetWithText(FilledButton, 'Start'), findsOneWidget);
  });
}
