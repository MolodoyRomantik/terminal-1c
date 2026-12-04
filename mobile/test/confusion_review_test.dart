import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:terminal_course/confusion_review.dart';

void main() {
  test('Practice captures the selected pair, survives reload and waits three days', () {
    final progress = {'total': 4, 'good': 3, 'termsV2': {'T16': {'correct': false}}};
    final now = DateTime.utc(2026, 12, 4, 8);
    final review = ConfusionReview(progress);
    expect(review.keys, isEmpty);
    review.record('T16', 'T09');
    final id = review.key('T09', 'T16');
    expect(review.entry(id)?['first'], 'T16');
    review.finish(id, now);
    final restored = ConfusionReview(jsonDecode(jsonEncode(progress)) as Map);
    expect(restored.available(id, now.add(const Duration(hours: 71))), isFalse);
    final due = now.add(const Duration(days: 3));
    expect(restored.available(id, due), isTrue);
    restored.finish(id, due);
    expect(restored.complete(id), isTrue);
    restored.record('T09', 'T16');
    expect(restored.keys, [id]);
    expect(restored.available(id, due), isTrue);
    expect(restored.progress['total'], 4);
    expect(restored.progress['good'], 3);
    expect(restored.progress['termsV2'], {'T16': {'correct': false}});
  });
}
