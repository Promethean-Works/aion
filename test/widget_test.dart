import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aion/src/app.dart';

void main() {
  testWidgets('shows system carousel', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AionApp()));
    expect(find.text('NES'), findsOneWidget);
  });
}
