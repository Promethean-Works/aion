import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'providers/app_providers.dart';
import 'screens/library_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/audio_service.dart';
import 'services/background_scrape.dart';

import 'theme/aion_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  AudioService.instance.init();
  Workmanager().initialize(callbackDispatcher);
  runApp(const ProviderScope(child: AionApp()));
}

class AionApp extends ConsumerWidget {
  const AionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ap = ref.watch(appearanceProvider);
    ref.watch(audioInitProvider);
    ref.watch(appearancePersistenceProvider);
    final onboarding = ref.watch(onboardingCompleteProvider);

    return MaterialApp(
      title: 'AION',
      debugShowCheckedModeBanner: false,
      theme: buildAionTheme(
        accent: ap.accentColor,
        theme: AionThemes.byId(ap.themeId),
      ),
      home: onboarding.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) =>
            Scaffold(body: Center(child: Text('Startup error: $e'))),
        data: (done) =>
            done ? const LibraryHomeScreen() : const OnboardingScreen(),
      ),
    );
  }
}
