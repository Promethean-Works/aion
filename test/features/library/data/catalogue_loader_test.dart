import 'package:aion/features/library/data/catalogue_loader.dart';
import 'package:aion/features/library/domain/catalogue_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled catalogue loads and validates', () async {
    final c = await loadCatalogue();
    expect(c.systems.length, greaterThanOrEqualTo(10));
    expect(c.emulators, isNotEmpty);
  });

  test('invalid JSON fails loudly', () {
    expect(
      () => parseCatalogue('{not json'),
      throwsA(isA<CatalogueFormatException>()),
    );
  });
}
