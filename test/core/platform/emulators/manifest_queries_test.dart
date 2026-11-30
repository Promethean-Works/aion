import 'dart:io';

import 'package:aion/features/library/data/catalogue_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Android 11+ hides packages not listed in <queries>; detection would
  // silently report "not installed" for a catalogue package missing there.
  test(
    'every catalogue package is declared in the manifest <queries>',
    () async {
      final catalogue = await loadCatalogue();
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final declared = RegExp(r'<package android:name="([^"]+)"')
          .allMatches(manifest)
          .map((m) => m.group(1))
          .toSet();
      final needed = {
        for (final e in catalogue.emulators.values) ...e.packageNames,
      };
      expect(needed.difference(declared), isEmpty);
    },
  );
}
