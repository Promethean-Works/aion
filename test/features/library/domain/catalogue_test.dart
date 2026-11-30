import 'package:aion/features/library/domain/catalogue.dart';
import 'package:aion/features/library/domain/catalogue_exception.dart';
import 'package:aion/features/library/domain/emulator_entry.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> emulator({
  String id = 'emu',
  String kind = 'standalone',
}) => {
  'id': id,
  'name': 'Emu',
  'kind': kind,
  'packageNames': ['com.example.emu'],
  'launch': {'action': 'android.intent.action.VIEW'},
  'status': 'stable',
};

Map<String, Object?> system({
  String id = 'nes',
  List<String> emulators = const ['emu'],
}) => {
  'id': id,
  'name': 'NES',
  'manufacturer': 'Nintendo',
  'group': 'nintendo',
  'extensions': ['NES'],
  'emulators': emulators,
};

Map<String, Object?> catalogue({
  List<Map<String, Object?>>? emulators,
  List<Map<String, Object?>>? systems,
}) => {
  'emulators': emulators ?? [emulator()],
  'systems': systems ?? [system()],
};

void expectFails(Object? json, String path) {
  expect(
    () => Catalogue.fromJson(json),
    throwsA(
      isA<CatalogueFormatException>().having((e) => e.path, 'path', path),
    ),
  );
}

void main() {
  test('parses a valid catalogue and normalises extensions', () {
    final c = Catalogue.fromJson(catalogue());
    expect(c.systems.single.extensions, ['nes']);
    expect(c.emulatorsFor(c.systems.single).single.id, 'emu');
  });

  test('a system with no emulators is still listed', () {
    final c = Catalogue.fromJson(catalogue(systems: [system(emulators: [])]));
    expect(c.emulatorsFor(c.systems.single), isEmpty);
  });

  test('an invalid emulator kind fails with its path', () {
    expectFails(
      catalogue(emulators: [emulator(kind: 'bogus')]),
      'catalogue.emulators[0].kind',
    );
  });

  test('a missing field fails with its path', () {
    final bad = system()..remove('name');
    expectFails(catalogue(systems: [bad]), 'catalogue.systems[0].name');
  });

  test('an unknown emulator reference fails', () {
    expectFails(
      catalogue(
        systems: [
          system(emulators: ['nope']),
        ],
      ),
      'catalogue.systems[0].emulators[0]',
    );
  });

  test('duplicate ids fail', () {
    expectFails(
      catalogue(systems: [system(), system()]),
      'catalogue.systems[1]',
    );
    expectFails(
      catalogue(emulators: [emulator(), emulator()]),
      'catalogue.emulators[1]',
    );
  });

  test('a new entry of an existing kind needs no Dart changes', () {
    final c = Catalogue.fromJson(
      catalogue(
        emulators: [
          emulator(id: 'a'),
          emulator(id: 'b'),
        ],
        systems: [
          system(emulators: ['a', 'b']),
        ],
      ),
    );
    expect(c.emulators.values.map((e) => e.kind).toSet(), {
      EmulatorKind.standalone,
    });
    expect(c.emulatorsFor(c.systems.single).map((e) => e.id), ['a', 'b']);
  });
}
