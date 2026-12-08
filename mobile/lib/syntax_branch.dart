import 'package:flutter/material.dart';
part 'syntax_lessons.dart';

const _paper = Color(0xfff8f6f0);
const _ink = Color(0xff293323);
const _olive = Color(0xff386443);
const _orange = Color(0xffaa421a);

class SyntaxBranch extends StatefulWidget {
  const SyntaxBranch({super.key, required this.progress, required this.onSave});
  final Map progress;
  final VoidCallback onSave;
  @override
  State<SyntaxBranch> createState() => _SyntaxBranchState();
}

class _SyntaxBranchState extends State<SyntaxBranch> {
  int? step, picked;
  int get completed => ((widget.progress['syntaxCompleted'] as int?) ?? 0).clamp(0, lessons.length).toInt();

  void open(int index) => setState(() {
    step = index;
    picked = null;
  });

  void answer(int value) {
    final index = step!;
    setState(() => picked = value);
    if (value == lessons[index].$6 && index == completed) {
      widget.progress['syntaxCompleted'] = index + 1;
      widget.onSave();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: step == null,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && step != null) setState(() => step = null);
    },
    child: Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(backgroundColor: _paper, foregroundColor: _ink,
        leading: BackButton(onPressed: () {
          if (step == null) { Navigator.pop(context); } else { setState(() => step = null); }
        }), title: const Text('Синтаксис 1С')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: ListView(key: ValueKey(step), padding: const EdgeInsets.fromLTRB(20,12,20,28),
          children: step == null ? catalogue() : lesson(step!)),
      ))),
    ),
  );

  List<Widget> catalogue() => [
    Text('Пройдено $completed из ${lessons.length}', style: const TextStyle(color: _olive, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    LinearProgressIndicator(value: completed / lessons.length, color: _olive, backgroundColor: const Color(0xffe1e4d7)),
    for (final (i, item) in lessons.indexed) ...[
      if ([0, 4, 8, 10].contains(i))
        Padding(padding: const EdgeInsets.only(top: 22, bottom: 6),
          child: Text(const {0:'Первые строки',4:'Условия',8:'Циклы',10:'Процедуры и функции'}[i]!,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: _ink))),
      Card(color: i == completed ? const Color(0xffffead3) : Colors.white, elevation: 0,
        child: ListTile(enabled: i <= completed,
          leading: CircleAvatar(backgroundColor: i < completed ? _olive : const Color(0xffefede3),
            child: i < completed ? const Icon(Icons.check, color: Colors.white) : Text('${i+1}', style: const TextStyle(color: _ink))),
          title: Text(item.$1), trailing: Icon(i <= completed ? Icons.chevron_right : Icons.lock_outline, size: 19),
          onTap: i <= completed ? () => open(i) : null)),
    ],
  ];

  List<Widget> lesson(int i) {
    final (title, rule, code, question, options, correct, reason) = lessons[i];
    final solved = picked == correct;
    return [
      Text('Шаг ${i+1} из ${lessons.length}', style: const TextStyle(color: _olive)),
      const SizedBox(height: 8),
      Text(title, style: const TextStyle(color: _ink, fontSize: 28, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Text(rule, style: const TextStyle(color: _ink, fontSize: 16, height: 1.4)),
      Container(margin: const EdgeInsets.symmetric(vertical: 18), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xffe6eedc), borderRadius: BorderRadius.circular(14)),
        child: SelectableText(code, style: const TextStyle(fontFamily: 'monospace', color: _ink, fontSize: 15, height: 1.5))),
      Text(question, style: const TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 18)),
      for (final (n, label) in options.indexed)
        Padding(padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(onPressed: solved ? null : () => answer(n),
            style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, foregroundColor: _ink, disabledForegroundColor: _ink,
              backgroundColor: picked != n ? Colors.white : solved ? const Color(0xffc7e6ac) : const Color(0xffffe0c3)),
            child: Text(label))),
      if (picked != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
        child: Semantics(liveRegion: true, child: Text(solved ? 'Верно! $reason' : 'Попробуй ещё раз. $reason', style: const TextStyle(color: _ink)))),
      if (solved) FilledButton(style: FilledButton.styleFrom(backgroundColor: _orange),
        onPressed: () { if (i+1 < lessons.length) { open(i+1); } else { setState(() => step = null); } },
        child: Text(i+1 < lessons.length ? 'Следующий шаг' : 'К списку шагов')),
    ];
  }
}
