import 'package:terminal_course/term_topics.dart';
import 'package:flutter/material.dart';


import 'package:flutter_test/flutter_test.dart';
import 'package:terminal_course/terminology.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Every term has an image and four distinct supported choices', () async {
    final terms = allTerms;
    expect(terms.length, 160);
    final ids = terms.map((t) => t['id']).toSet();
    expect(ids.length, 160);
    final assigned = termTopics.expand((t) => t.numbers.map(termId)).toList();
    expect(assigned.length, ids.length);
    expect(assigned.toSet(), ids);
    for (final t in termTopics) {
      expect(t.numbers.length % 4, 0);
    }
    for (final term in terms) {
      final options = term['options'] as List;
      expect(options.length, 4);
      expect(options.map((o) => o['id']).toSet().length, 4);
      expect(options.where((o) => o['id'] == term['id']).length, 1);
      for (final option in options) {
        expect(ids.contains(option['id']), isTrue);
        expect((option['explanation'] as String).isNotEmpty, isTrue);
      }
      if (term['example'] != null) {
        if (int.parse((term['id'] as String).substring(1)) <= 152) expect(term['english'], isNotEmpty);
        continue;
      }
      expect(term['screenImage'], startsWith('assets/terminology/'));
      expect(term['screenSource'], startsWith('https://'));
      expect((term['screenTitle'] as String).isNotEmpty, isTrue);
    }
  });
  test('120 questions select screenshots and arithmetic keeps its example', () async {
    final illustrated = allTerms
        .where((t) => t['screenImage'] != null)
        .toList();
    expect(illustrated.length, 120);
    expect(
      allTerms.firstWhere((t) => t['id'] == 'T107')['screenImage'],
      isNull,
    );
    expect(illustrated.every((t) => (t['screenImage'] as String).startsWith('assets/terminology/') && (t['screenTitle'] as String).isNotEmpty), isTrue);
  });
  for (final width in [320.0, 414.0]) {
    testWidgets('Four answers, feedback, retry and saved progress at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 740);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = <String, dynamic>{};
      int saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: TerminologyPage(progress: state, onSave: () => saves++),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Темы').last);
      await tester.tap(find.text('Темы').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Документы'), 140);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Документы'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Документы'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Билет 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Проверить себя'));
      await tester.pumpAndSettle();
      expect(find.text('Вопрос 1 из 4'), findsOneWidget);
      final thumbnail = find.byType(Image).first;
      await tester.ensureVisible(thumbnail);
      await tester.tap(thumbnail);
      await tester.pumpAndSettle();
      final viewer = find.byType(InteractiveViewer);
      expect(tester.widget<InteractiveViewer>(viewer)
          .transformationController!.value.entry(0, 0), 2);
      await tester.tap(viewer);
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
      expect(find.text('Вопрос 1 из 4'), findsOneWidget);
      expect(saves, 0);
      final terms = allTerms;
      for (int n = 0; n < 4; n++) {
        if (n > 0) {
          await tester.tap(find.text('Проверить себя'));
          await tester.pumpAndSettle();
        }
        final term = terms.firstWhere(
          (e) => e['id'] == termId([1, 16, 17, 18][n]),
        );
        final answer = n == 0
            ? (term['options'] as List)[1]['text']
            : term['term'];
        final target = find.text(answer as String);
        await tester.scrollUntilVisible(target, 150);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.text(n == 0 ? 'Почему ответ не подошёл' : 'Верно!'), findsOneWidget);
        if (n == 0) {
          expect(
            find.text((term['options'] as List)[1]['explanation']),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
        expect(saves, n + 1);
        await tester.tap(find.text(n == 3 ? 'Показать результат' : 'Дальше'));
        await tester.pumpAndSettle();
      }
      expect(find.text('С первой попытки — 3 из 4.'), findsOneWidget);
      expect(state['total'], 4);
      final retry = find.text('Повторить ошибки · 1');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Вопрос 1 из 1'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Хозяйственное событие'), 150);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Хозяйственное событие'));
      await tester.pumpAndSettle();
      expect((state['termsV2'] as Map)['T01']['correct'], isTrue);
      expect((state['termsV2'] as Map)['T01']['attempts'], 2);
      expect(saves, 5);
      expect(tester.takeException(), isNull);
    });
  }
}
