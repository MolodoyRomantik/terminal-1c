import 'package:flutter/material.dart';
import 'path_data.dart';

const _bg = Color(0xfff4f0e5);
const _panel = Color(0xfffffdf6);
const _line = Color(0xffd9d6c4);
const _mint = Color(0xffa43d13);
const _white = Color(0xff282c1f);
const _muted = Color(0xff59604a);
const _gold = Color(0xff995018);

class LearningPath extends StatefulWidget {
  final int completed;
  final void Function(int index) onComplete;
  const LearningPath({super.key, required this.completed, required this.onComplete});
  @override
  State<LearningPath> createState() => _LearningPathState();
}

class _LearningPathState extends State<LearningPath> {
  late int selected;
  int get total => pathChapters.length * 5;
  int get current => widget.completed.clamp(0, total - 1).toInt();
  int get chapter => selected ~/ 5;
  Map<String, dynamic> step(int i) => pathChapters[i ~/ 5]['steps'][i % 5] as Map<String, dynamic>;
  String status(int i) => i < widget.completed ? 'Пройдено' : i == current ? 'Текущий шаг' : 'Закрыто';
  @override
  void initState() { super.initState(); selected = current; }

  void pickChapter(int c) {
    setState(() => selected = c == current ~/ 5 ? current : c * 5);
  }

  Future<void> chapters() async {
    final c = await showModalBottomSheet<int>(
      context: context, backgroundColor: _bg, showDragHandle: true, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .72),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(12), child: Text('Главы курса', style: TextStyle(fontSize: 22, color: _white))),
          Flexible(child: ListView.builder(shrinkWrap: true, itemCount: pathChapters.length, itemBuilder: (_, i) {
            final done = (widget.completed - i * 5).clamp(0, 5);
            return ListTile(
              leading: Text((i + 1).toString().padLeft(2, '0'), style: const TextStyle(color: _mint)),
              title: Text(pathChapters[i]['title'], style: const TextStyle(color: _white)),
              subtitle: Text(done == 5 ? 'Пройдена' : i == current ~/ 5 ? 'Текущая глава' : 'Откроется после главы $i', style: const TextStyle(color: _muted)),
              trailing: Text('$done/5', style: const TextStyle(color: _muted)),
              onTap: () => Navigator.pop(ctx, i),
            );
          })),
        ]),
      )),
    );
    if (mounted && c != null) pickChapter(c);
  }

  Future<void> open() async {
    final i = selected;
    final done = i < widget.completed;
    if (i > current) { setState(() => selected = current); return; }
    final passed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) =>
      _PathLesson(data: step(i), number: i + 1, done: done)));
    if (!mounted || passed != true || done || i != widget.completed) return;
    widget.onComplete(i);
    setState(() => selected = (i + 1).clamp(0, total - 1).toInt());
  }

  Widget _node(int index) {
    final done = index < widget.completed;
    final active = index == current && !done;
    final picked = selected == index;
    final boss = step(index)['boss'] == true;
    final fill = done ? const Color(0xffdbe3c7) : active ? _mint : _panel;
    final foreground = done ? const Color(0xff344624) : active ? Colors.white : _white;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(width: 218, height: 72, child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(22)),
        child: Material(
        color: Colors.transparent, clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: picked ? _mint : _line)),
        child: Semantics(selected: picked, label: status(index), child: ListTile(
          dense: true, onTap: () => setState(() => selected = index),
          leading: Icon(done ? Icons.check_rounded : boss ? Icons.flag_outlined :
            active ? Icons.play_arrow_rounded : Icons.lock_outline, color: foreground),
          title: Text(step(index)['title'], style: TextStyle(
            color: foreground, fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(boss ? 'Практика на ПК' : 'Шаг ${index + 1}',
            style: TextStyle(color: foreground)),
        )),
      ))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = pathChapters[chapter];
    final locked = selected > current;
    final boss = step(selected)['boss'] == true;
    return ColoredBox(color: _bg, child: Column(children: [
      Expanded(child: ListView(key: ValueKey(chapter), padding: const EdgeInsets.fromLTRB(18, 8, 18, 12), children: [
        Row(children: [
          Expanded(child: TextButton.icon(onPressed: chapters, icon: const Icon(Icons.layers_outlined, size: 17),
            label: Text('Глава ${chapter + 1} из ${pathChapters.length}'), style: TextButton.styleFrom(alignment: Alignment.centerLeft, foregroundColor: _mint))),
          IconButton(tooltip: 'Предыдущая глава', onPressed: chapter > 0 ? () => pickChapter(chapter - 1) : null, icon: const Icon(Icons.chevron_left)),
          IconButton(tooltip: 'Следующая глава', onPressed: chapter + 1 < pathChapters.length ? () => pickChapter(chapter + 1) : null, icon: const Icon(Icons.chevron_right)),
        ]),
        Text(data['title'], style: const TextStyle(color: _white, fontSize: 29, fontWeight: FontWeight.w700, height: 1.1)),
        const SizedBox(height: 8),
        Text(data['description'], style: const TextStyle(color: _muted, height: 1.36)),
        const SizedBox(height: 18),
        if (locked)
          Text('Откроется после шага $selected.', style: const TextStyle(color: _muted)),
        for (var group = chapter; group < pathChapters.length; group++) ...[
          if (group != chapter)
            Padding(padding: const EdgeInsets.only(top: 24, bottom: 8),
              child: Text(pathChapters[group]['title'], style: const TextStyle(
                color: _white, fontSize: 23, fontWeight: FontWeight.w800))),
          for (var n = 0; n < 5; n++)
            Align(alignment: Alignment(const [-.62, 0.0, .62, 0.0, -.62][n], 0),
              child: _node(group * 5 + n)),
        ],
      ])),
      Container(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
        decoration: const BoxDecoration(
          color: _panel, border: Border(top: BorderSide(color: _line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(step(selected)['title'], key: ValueKey(selected),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 6),
          _button(locked ? 'К текущему шагу' : selected < widget.completed
            ? 'Повторить шаг' : boss ? 'Открыть практику' : 'Начать урок', open),
        ]),
      ),
    ]));
  }
}

Widget _button(String label, VoidCallback? onPressed) => SizedBox(width: double.infinity, child: FilledButton(
  onPressed: onPressed, style: FilledButton.styleFrom(backgroundColor: _mint, foregroundColor: Colors.white,
    minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
  child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
));

class _PathLesson extends StatefulWidget {
  final Map<String, dynamic> data;
  final int number;
  final bool done;
  const _PathLesson({required this.data, required this.number, required this.done});
  @override
  State<_PathLesson> createState() => _PathLessonState();
}

class _PathLessonState extends State<_PathLesson> {
  final checks = <int>{};
  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final boss = d['boss'] == true;
    final criteria = (d['check'] as String).split('|').where((s) => s.trim().isNotEmpty).toList();
    final checked = criteria.isNotEmpty && checks.length == criteria.length;
    return Scaffold(backgroundColor: _bg, appBar: AppBar(title: Text('${boss ? "Практика на ПК" : "Урок"} · ${widget.number}'), backgroundColor: _bg, foregroundColor: _white),
      body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), children: [
          Text(d['title'], style: const TextStyle(color: _white, fontSize: 26, fontWeight: FontWeight.w700, height: 1.12)),
          const SizedBox(height: 16),
          if (d['objective'] != null && d['objective'] != d['title']) ...[
            Text(d['objective'], style: const TextStyle(color: _muted, height: 1.35)),
            const SizedBox(height: 12),
          ],
          SelectableText(d['learn'], style: const TextStyle(color: _white, height: 1.5, fontSize: 16)),
          const SizedBox(height: 20),
          const Text('Попробуй в 1С', style: TextStyle(color: _mint, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SelectableText(d['task'], style: const TextStyle(color: _white, height: 1.5, fontSize: 16)),
          const SizedBox(height: 20),
          const Text('Самопроверка', style: TextStyle(color: _gold, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (var i = 0; i < criteria.length; i++)
            CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, activeColor: _mint, checkColor: Colors.white,
              value: widget.done || checks.contains(i), onChanged: widget.done ? null : (v) => setState(() { if (v == true) { checks.add(i); } else { checks.remove(i); } }),
              title: Text(criteria[i].trim(), style: const TextStyle(color: _white, height: 1.4))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 10), child: _button(widget.done ? 'Вернуться на карту' : 'Завершить шаг',
          widget.done || checked ? () => Navigator.pop(context, !widget.done && checked) : null)),
      ])))) );
  }
}
