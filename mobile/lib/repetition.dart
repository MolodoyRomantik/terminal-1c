const repetitionDays = [1, 3, 7, 14, 30];

DateTime? nextReview(Map record) =>
    DateTime.tryParse(record['reviewDate']?.toString() ?? '');

Map<String, dynamic> reviewAfterAnswer(Map previous, bool correct, DateTime now) {
  final due = nextReview(previous);
  // An extra correct answer before the due date does not advance the schedule.
  if (correct && due != null && now.isBefore(due)) {
    return {'reviewDate': previous['reviewDate'], 'reviewLevel': previous['reviewLevel']};
  }
  final oldLevel = (previous['reviewLevel'] as int?) ?? -1;
  final level = correct ? (oldLevel + 1).clamp(0, repetitionDays.length - 1).toInt() : -1;
  final days = level < 0 ? 1 : repetitionDays[level];
  return {
    'reviewLevel': level,
    'reviewDate': DateTime(now.year, now.month, now.day + days).toIso8601String(),
  };
}
