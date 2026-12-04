part of 'terminology.dart';

extension _PairPractice on _TerminologyPageState {
  ConfusionReview get pairReview => ConfusionReview(widget.progress);

  List<Widget> pairTiles() {
    final review = pairReview;
    final byId = {for (final card in cards) card.id: card};
    final active = review.keys.where((id) => !review.complete(id)).toList();
    active.sort((a, b) => (review.due(a)?.millisecondsSinceEpoch ?? 0)
        .compareTo(review.due(b)?.millisecondsSinceEpoch ?? 0));
    return [
      for (final id in active)
        if (byId.containsKey(review.entry(id)?['first']) &&
            byId.containsKey(review.entry(id)?['second']))
          Builder(builder: (context) {
            final a = byId[review.entry(id)!['first']]!;
            final b = byId[review.entry(id)!['second']]!;
            final due = review.due(id)?.toLocal();
            final ready = review.available(id, DateTime.now());
            return Card(
              color: _surface,
              child: ListTile(
                enabled: ready,
                leading: const Icon(Icons.compare_arrows),
                title: Text('${a.term} или ${b.term}?'),
                subtitle: Text(due == null ? 'Различить на двух примерах' :
                    ready ? 'Пора закрепить на новых примерах' :
                    'Повторение ${due.day}.${due.month.toString().padLeft(2, '0')} в ${TimeOfDay.fromDateTime(due).format(context)}'),
                onTap: ready ? () => openPair(a.id, b.id) : null,
              ),
            );
          }),
    ];
  }

  Future<void> openPair(String first, String second) async {
    final review = pairReview;
    final id = review.key(first, second);
    if (!review.available(id, DateTime.now())) return;
    final a = cards.firstWhere((c) => c.id == first);
    final b = cards.firstWhere((c) => c.id == second);
    final delayed = review.due(id) != null;
    final completed = await showDialog<bool>(
      context: context,
      builder: (_) => _PairDialog(a: a, b: b, delayed: delayed),
    );
    if (!mounted || completed != true) return;
    review.finish(id, DateTime.now());
    widget.onSave();
    refreshPairPractice();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
      delayed ? 'Пара закреплена' : 'Новые примеры откроются через три дня',
    )));
  }
}

class _PairDialog extends StatefulWidget {
  final TermCard a, b;
  final bool delayed;
  const _PairDialog({required this.a, required this.b, required this.delayed});
  @override
  State<_PairDialog> createState() => _PairDialogState();
}

class _PairDialogState extends State<_PairDialog> {
  int index = 0;
  TermCard? answer;
  late final terms = [widget.a, widget.b]..shuffle();
  late final options = [widget.a, widget.b]..shuffle();

  @override
  Widget build(BuildContext context) {
    final target = terms[index];
    final custom = confusionCases[target.id];
    final question = widget.delayed
        ? custom?.$2 ?? target.question
        : custom?.$1 ?? 'Какое понятие подходит к описанию?\n\n${target.definition}';
    return AlertDialog(
      scrollable: true,
      title: Text('Различи термины · ${index + 1}/2'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(question),
          const SizedBox(height: 12),
          for (final option in options)
            OutlinedButton(
              onPressed: answer == target ? null : () => setState(() => answer = option),
              child: Text(option.term),
            ),
          if (answer != null) ...[
            const SizedBox(height: 8),
            Text(answer == target ? 'Верно. ${target.hint}' :
                '«${answer!.term}» — ${answer!.definition} Попробуй ещё раз.',
              style: TextStyle(color: answer == target ? _green : _red)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть')),
        if (answer == target)
          FilledButton(
            onPressed: index == 1 ? () => Navigator.pop(context, true) :
                () => setState(() { index++; answer = null; }),
            child: Text(index == 1 ? 'Завершить' : 'Дальше'),
          ),
      ],
    );
  }
}
