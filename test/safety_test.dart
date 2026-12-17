import 'package:crossgym/core/i18n.dart';
import 'package:crossgym/features/profile/safety_screen.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('safety notices are translated into every language', () {
    for (final l in AppLang.values.where((l) => l != AppLang.en)) {
      expect(trIn(l, 'Health and safety'), isNot('Health and safety'),
          reason: l.code);
      expect(
          trIn(
              l,
              'Warm up first and scale to your level. Stop if you feel pain, '
              'dizziness or unwell.'),
          isNot(startsWith('Warm up')),
          reason: l.code);
    }
  });

  testWidgets('health and safety screen shows the main warning',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SafetyScreen()));
    await tester.pump();
    expect(find.text('Health and safety'), findsOneWidget);
    expect(find.textContaining('not medical advice'), findsWidgets);
  });
}
