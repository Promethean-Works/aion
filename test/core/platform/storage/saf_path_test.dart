import 'package:aion/core/platform/storage/saf_path.dart';
import 'package:flutter_test/flutter_test.dart';

const ext = 'content://com.android.externalstorage.documents/tree/';

void main() {
  test('primary volume maps to /storage/emulated/0', () {
    expect(
      realPathFor('${ext}primary%3ARoms%2FNES', 'mario.nes'),
      '/storage/emulated/0/Roms/NES/mario.nes',
    );
  });

  test('a removable volume maps to /storage/<id>', () {
    expect(
      realPathFor('${ext}1A2B-3C4D%3AGames', 'psp/game.iso'),
      '/storage/1A2B-3C4D/Games/psp/game.iso',
    );
  });

  test('a whole-volume grant has no folder segment', () {
    expect(
      realPathFor('${ext}primary%3A', 'a.nes'),
      '/storage/emulated/0/a.nes',
    );
  });

  test('other providers and bad URIs give null', () {
    expect(
      realPathFor(
        'content://com.android.providers.downloads.documents/tree/x',
        'a',
      ),
      isNull,
    );
    expect(realPathFor('not a uri', 'a'), isNull);
    expect(realPathFor('${ext}noColon', 'a'), isNull);
  });
}
