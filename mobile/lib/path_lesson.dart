part of 'learning_path.dart';

class _PathLesson extends StatefulWidget {
  final Map<String, dynamic> data;
  final int number;
  final bool done;

  const _PathLesson({
    required this.data,
    required this.number,
    required this.done,
  });

  @override
  State<_PathLesson> createState() => _PathLessonState();
}

class _PathLessonState extends State<_PathLesson> {
  static const ink = Color(0xff293128);
  static const olive = Color(0xff374936);
  static const rust = Color(0xffac400d);
  static const paper = Color(0xfffffdf8);
  static const rule = Color(0xffdedecd);
  static const body = TextStyle(fontSize: 16, height: 1.52, color: ink);
  final checks = <int>{};

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final practice = data['boss'] == true;
    final criteria = (data['check'] as String)
        .split('|')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final count = widget.done ? criteria.length : checks.length;
    final ready =
        widget.done || (criteria.isNotEmpty && count == criteria.length);
    final chapter = pathChapters[(widget.number - 1) ~/ 5]['title'] as String;
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        title: Text(
          chapter,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                    children: [
                      Row(
                        children: [
                          Container(width: 24, height: 3, color: rust),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              '${practice ? "ПРАКТИКА НА ПК" : "УРОК"}  /  ${widget.number.toString().padLeft(2, "0")}',
                              style: const TextStyle(
                                color: rust,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        data['title'],
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 36,
                          height: 1.09,
                          letterSpacing: -1,
                          color: ink,
                        ),
                      ),
                      if (data['objective'] != null &&
                          data['objective'] != data['title']) ...[
                        const SizedBox(height: 12),
                        Text(
                          data['objective'],
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xff53604d),
                            height: 1.45,
                          ),
                        ),
                      ],
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(color: rule, height: 1),
                      ),
                      SelectableText(data['learn'], style: body),
                      const SizedBox(height: 22),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: olive,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.desktop_windows_outlined,
                                    color: Color(0xffffb17c),
                                    size: 20,
                                  ),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Попробуй в 1С',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 19,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SelectableText(
                                data['task'],
                                style: body.copyWith(color: paper),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Самопроверка',
                              style: TextStyle(
                                color: ink,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '$count / ${criteria.length}',
                            style: const TextStyle(
                              color: olive,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < criteria.length; i++) ...[
                        const Divider(height: 1, color: rule),
                        CheckboxListTile(
                          dense: false,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: olive,
                          checkColor: Colors.white,
                          value: widget.done || checks.contains(i),
                          onChanged: widget.done
                              ? null
                              : (value) => setState(() {
                                  if (value == true) {
                                    checks.add(i);
                                  } else {
                                    checks.remove(i);
                                  }
                                }),
                          title: Text(
                            criteria[i],
                            style: body.copyWith(fontSize: 15),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: paper,
                    border: Border(top: BorderSide(color: rule)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: ready
                            ? () => Navigator.pop(context, !widget.done)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: rust,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 50),
                        ),
                        icon: Icon(
                          widget.done
                              ? Icons.keyboard_return_rounded
                              : Icons.check_rounded,
                          size: 20,
                        ),
                        label: Text(
                          widget.done ? 'Вернуться к пути' : 'Завершить урок',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
