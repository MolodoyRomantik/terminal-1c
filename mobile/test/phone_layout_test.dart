import 'terminology_test.dart' as terminology;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terminal_course/main.dart' as course;

void main() {
  terminology.main();
  for (final size in [const Size(414, 768), const Size(320, 568)]) {
    testWidgets('Home content stays above tabs at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: course.Course({
        'lessons': [{'title': 'Зачем заводу 1С'}],
      }, {})));
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final bar = tester.getRect(find.byWidget(scaffold.bottomNavigationBar!));
      expect(bar.height, lessThan(100));
      expect(bar.bottom, size.height);
      expect(tester.getRect(find.text('Начать урок')).bottom, lessThan(bar.top));
      await tester.tap(find.text('Термины'));
      await tester.pumpAndSettle();
      expect(find.text('Термины 1С').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Saved progress restores the current boss and gates the next chapter', (tester) async {
    final state = <String, dynamic>{'learningPath90Completed': 4, 'at': 2};
    final data = {'lessons': List.generate(60, (i) => {'title': 'Урок ${i + 1}'})};
    await tester.pumpWidget(MaterialApp(home: course.Course(data, state)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Следующая глава'));
    await tester.pumpAndSettle();
    expect(find.text('Откроется после шага 5.'), findsOneWidget);
    await tester.tap(find.text('К текущему шагу'));
    await tester.pumpAndSettle();
    expect(state['learningPath90Completed'], 4);

    await tester.tap(find.text('Открыть практику'));
    await tester.pumpAndSettle();
    final finish = find.widgetWithText(FilledButton, 'Завершить шаг');
    expect(tester.widget<FilledButton>(finish).onPressed, isNull);
    final scroll = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    final unchecked = find.byWidgetPredicate((w) => w is CheckboxListTile && w.value == false);
    for (int i = 0; i < 20 && tester.widget<FilledButton>(finish).onPressed == null; i++) {
      for (int j = 0; unchecked.evaluate().isEmpty && j < 30; j++) {
        await tester.drag(scroll, const Offset(0, -140));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(unchecked.first);
      await tester.pumpAndSettle();
      await tester.tap(unchecked.first);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<FilledButton>(finish).onPressed, isNotNull);
    await tester.tap(finish);
    await tester.pumpAndSettle();
    expect(state['learningPath90Completed'], 5);
    expect(state['at'], 2);
    expect(find.text('Глава 2 из 18'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: course.Course(data, Map.of(state))));
    await tester.pumpAndSettle();
    expect(find.text('Глава 2 из 18'), findsOneWidget);
    await tester.tap(find.byTooltip('Предыдущая глава'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Повторить шаг'));
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is CheckboxListTile && w.onChanged != null), findsNothing);
    await tester.tap(find.text('Вернуться на карту'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Прогресс'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 90'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Terminology opens the illustrated training library', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(414, 768);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: course.Course({
      'lessons': [{'title': 'Зачем заводу 1С'}],
    }, {})));
    await tester.tap(find.text('Термины'));
    await tester.pumpAndSettle();

    
    await tester.pumpAndSettle();
    expect(find.text('Термины 1С'), findsOneWidget);
    expect(find.text('Тренировка 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
