import 'package:flutter/material.dart';
import 'path_data.dart';
part 'path_lesson.dart';

const _bg = Color(0xfff7f4eb);
const _panel = Color(0xfffffdf6);
const _line = Color(0xffd9d6c4);
const _mint = Color(0xffaa4019);
const _white = Color(0xff282c1f);
const _muted = Color(0xff59604a);

class LearningPath extends StatefulWidget {
  final int completed;
  final void Function(int index) onComplete;
  const LearningPath({
    super.key,
    required this.completed,
    required this.onComplete,
  });
  @override
  State<LearningPath> createState() => _LearningPathState();
}

class _LearningPathState extends State<LearningPath> {
  late int selected;
  int get total => pathChapters.length * 5;
  int get current => widget.completed.clamp(0, total - 1).toInt();
  int get chapter => selected ~/ 5;
  Map<String, dynamic> step(int i) =>
      pathChapters[i ~/ 5]['steps'][i % 5] as Map<String, dynamic>;
  String status(int i) => i < widget.completed
      ? 'Пройдено'
      : i == current
      ? 'Текущий шаг'
      : 'Закрыто';
  @override
  void initState() {
    super.initState();
    selected = current;
  }

  void pickChapter(int c) {
    setState(() => selected = c == current ~/ 5 ? current : c * 5);
  }

  Future<void> chapters() async {
    final c = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _bg,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * .72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Главы курса',
                  style: TextStyle(fontSize: 22, color: _white),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: pathChapters.length,
                  itemBuilder: (_, i) {
                    final done = (widget.completed - i * 5).clamp(0, 5);
                    return ListTile(
                      leading: Text(
                        (i + 1).toString().padLeft(2, '0'),
                        style: const TextStyle(color: _mint),
                      ),
                      title: Text(
                        pathChapters[i]['title'],
                        style: const TextStyle(color: _white),
                      ),
                      subtitle: Text(
                        done == 5
                            ? 'Пройдена'
                            : i == current ~/ 5
                            ? 'Текущая глава'
                            : 'Откроется после главы $i',
                        style: const TextStyle(color: _muted),
                      ),
                      trailing: Text(
                        '$done/5',
                        style: const TextStyle(color: _muted),
                      ),
                      onTap: () => Navigator.pop(ctx, i),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && c != null) pickChapter(c);
  }

  Future<void> open() async {
    final i = selected;
    final done = i < widget.completed;
    if (i > current) {
      setState(() => selected = current);
      return;
    }
    final passed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _PathLesson(data: step(i), number: i + 1, done: done),
      ),
    );
    if (!mounted || passed != true || done || i != widget.completed) return;
    widget.onComplete(i);
    setState(() => selected = (i + 1).clamp(0, total - 1).toInt());
  }

  Widget _node(int index) {
    final complete = index < widget.completed;
    final active = index == current && !complete;
    final picked = index == selected;
    final boss = step(index)['boss'] == true;
    final ink = active
        ? const Color(0xffb1461e)
        : complete
        ? const Color(0xff445837)
        : _muted;
    final fill = active
        ? const Color(0xfff38b51)
        : complete
        ? const Color(0xff475b39)
        : const Color(0xffe7e6d8);
    return LayoutBuilder(
      builder: (context, box) {
        final indent =
            const [0, 1, 2, 1, 0][index % 5] *
            (box.maxWidth * .095).clamp(18.0, 50.0);
        return Padding(
          padding: EdgeInsets.only(left: indent, bottom: 5),
          child: Semantics(
            button: true,
            selected: picked,
            label: status(index),
            child: InkWell(
              onTap: () => setState(() => selected = index),
              borderRadius: BorderRadius.circular(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 76),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fill,
                        border: Border.all(
                          color: picked ? ink : const Color(0xffcecfbd),
                          width: picked ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        complete
                            ? Icons.check_rounded
                            : active
                            ? Icons.play_arrow_rounded
                            : boss
                            ? Icons.flag_outlined
                            : Icons.lock_outline_rounded,
                        color: complete
                            ? Colors.white
                            : active
                            ? const Color(0xff402618)
                            : ink,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${boss ? "ПРАКТИКА" : "УРОК"}  ${(index + 1).toString().padLeft(2, "0")}',
                            style: TextStyle(
                              color: ink,
                              fontSize: 10,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            step(index)['title'],
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.18,
                              color: picked ? _white : _muted,
                              fontWeight: picked
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = pathChapters[chapter];
    final locked = selected > current;
    final boss = step(selected)['boss'] == true;
    final done = (widget.completed - chapter * 5).clamp(0, 5);
    return ColoredBox(
      color: _bg,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              key: ValueKey(chapter),
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              children: [
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xff394735),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        right: -9,
                        top: 44,
                        child: ExcludeSemantics(
                          child: CustomPaint(
                            size: Size(93, 106),
                            painter: _Folio(),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 16, 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: chapters,
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xfff0e5c9,
                                        ),
                                        padding: EdgeInsets.zero,
                                      ),
                                      child: Text(
                                        'Глава ${chapter + 1} из ${pathChapters.length}',
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Предыдущая глава',
                                  onPressed: chapter > 0
                                      ? () => pickChapter(chapter - 1)
                                      : null,
                                  icon: const Icon(Icons.chevron_left),
                                  color: Colors.white,
                                  disabledColor: Colors.white38,
                                ),
                                IconButton(
                                  tooltip: 'Следующая глава',
                                  onPressed: chapter + 1 < pathChapters.length
                                      ? () => pickChapter(chapter + 1)
                                      : null,
                                  icon: const Icon(Icons.chevron_right),
                                  color: Colors.white,
                                  disabledColor: Colors.white38,
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 64),
                              child: Text(
                                data['title'],
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 34,
                                  height: 1.05,
                                  letterSpacing: -1,
                                  color: Color(0xfffffaed),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.only(right: 62),
                              child: Text(
                                data['description'],
                                style: const TextStyle(
                                  color: Color(0xffe0e6d6),
                                  fontSize: 14,
                                  height: 1.32,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                for (int i = 0; i < 5; i++)
                                  Expanded(
                                    child: Container(
                                      height: 4,
                                      margin: const EdgeInsets.only(right: 4),
                                      decoration: BoxDecoration(
                                        color: i < done
                                            ? const Color(0xffffac70)
                                            : const Color(0xff6a7763),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                Text(
                                  '$done / 5',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (locked)
                  Text(
                    'Откроется после шага $selected.',
                    style: const TextStyle(color: _muted),
                  ),
                for (var n = 0; n < 5; n++) _node(chapter * 5 + n),
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: _panel,
              border: Border(top: BorderSide(color: _line)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: _button(
                locked
                    ? 'К текущему шагу'
                    : selected < widget.completed
                    ? 'Повторить шаг'
                    : boss
                    ? 'Открыть практику'
                    : 'Начать урок',
                open,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Folio extends CustomPainter {
  const _Folio();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(13, 20);
    canvas.rotate(-.22);
    for (var i = 2; i >= 0; i--) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * 4.0, i * 3.0, 64, 76),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = [
            const Color(0xffe6deba),
            const Color(0xff9caa83),
            const Color(0xff7d8e6b),
          ][i],
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xff394735),
      );
    }
    final pen = Paint()
      ..color = const Color(0xffa6ad91)
      ..strokeWidth = .7;
    for (var y = 15.0; y < 73; y += 7) {
      canvas.drawLine(Offset(4, y), Offset(60, y), pen);
    }
    for (var x = 9.0; x < 63; x += 7) {
      canvas.drawLine(Offset(x, 12), Offset(x, 71), pen);
    }
    canvas.drawRect(
      const Rect.fromLTWH(42, 0, 10, 29),
      Paint()..color = const Color(0xffed8550),
    );
  }

  @override
  bool shouldRepaint(_Folio oldDelegate) => false;
}

Widget _button(String label, VoidCallback? onPressed) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: _mint,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  ),
);
