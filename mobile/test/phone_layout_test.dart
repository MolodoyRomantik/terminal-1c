import 'confusion_review_test.dart' as confusion;
import 'terminology_test.dart' as terminology;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terminal_course/terminology.dart';

void main() {
  terminology.main();
  confusion.main();
  for (final size in [const Size(320, 568), const Size(414, 768)]) {
    testWidgets('Topic catalogue, tickets and saved progress at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: TerminologyPage(
            progress: {
              'termsV2': {
                'T04': {'correct': true, 'attempts': 1},
              },
            },
            onSave: () {},
          ),
        ),
      );
      expect(find.text('1 из 160'), findsOneWidget);
      await tester.ensureVisible(find.text('Темы').last);
      await tester.tap(find.text('Темы').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Как устроена программа'), 120);
      await tester.tap(find.text('Как устроена программа'));
      await tester.pumpAndSettle();
      expect(find.text('Билет 2'), findsOneWidget);
      await tester.tap(find.text('Билет 1'));
      await tester.pumpAndSettle();
      expect(find.text('Вопрос 1 из 4'), findsOneWidget);
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Билет 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Тематические билеты'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
