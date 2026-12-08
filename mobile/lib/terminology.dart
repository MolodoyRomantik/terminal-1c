import 'term_topics.dart';
import 'repetition.dart';
import 'syntax_branch.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'confusion_review.dart';
part 'ticket_press.dart';
part 'confusion_practice.dart';
part 'screenshot_tasks.dart';

const _bg = Color(0xfff8f6f0);
const _surface = Color(0xfffffefa);
const _accent = Color(0xffbb4815);
const _muted = Color(0xff60634f);
const _green = Color(0xff346342);
const _red = Color(0xff933b32);

enum _Section { desk, topics, errors, review }

class TermOption {
  final String id, text, explanation;
  TermOption(Map<String, dynamic> json)
    : id = json['id'],
      text = json['text'],
      explanation = json['explanation'];
}

class TermCard {
  final String id,
      term,
      question,
      definition,
      association,
      image,
      hint,
      screenTitle;
  final String? example, english;
  final int lesson;
  final List<TermOption> options;
  TermCard(Map<String, dynamic> json)
    : id = json['id'],
      term = json['term'],
      question = json['question'],
      definition = json['definition'],
      association = json['association'],
      example = json['example'],
      english = json['english'],
      image = json['screenImage'] ?? '',
      screenTitle = json['screenTitle'] ?? '',
      hint = json['hint'],
      lesson = json['lesson'],
      options = (json['options'] as List)
          .map((item) => TermOption(Map<String, dynamic>.from(item)))
          .toList();
}

bool isWorkCase(TermCard card) => card.id.startsWith('T') && (int.tryParse(card.id.substring(1)) ?? 0) >= 153;

class TerminologyPage extends StatefulWidget {
  final Map progress;
  final bool embedded;
  final VoidCallback onSave;
  const TerminologyPage({
    super.key,
    required this.progress,
    this.embedded = false,
    required this.onSave,
  });
  @override
  State<TerminologyPage> createState() => _TerminologyPageState();
}

class _TerminologyPageState extends State<TerminologyPage> {
  List<TermCard> cards = [], session = [];
  List<TermOption> choices = [];
  final List<TermCard> mistakes = [];
  final scroll = ScrollController();
  final feedbackKey = GlobalKey();
  TermOption? selected;
  String? error;
  bool loading = true, finished = false;
  int index = 0, correct = 0;
  int? pack;
  TermTopic? topic;
  _Section section = _Section.desk;
  bool wrong(TermCard card) => (records[card.id] as Map?)?['correct'] == false;
  void visit(_Section next) {
    setState(() {
      section = next;
      topic = null;
      session = [];
      finished = false;
      selected = null;
    });
    top();
  }

  final byId = <String, TermCard>{};
  bool studying = false;

  List<TermCard> topicCards(TermTopic t) {
    return [for (final n in t.numbers) byId[termId(n)]!];
  }

  bool known(TermCard c) => (records[c.id] as Map?)?['correct'] == true;
  void choose(TermTopic? t) {
    setState(() {
      topic = t;
      session = [];
      finished = false;
      selected = null;
      pack = null;
    });
    top();
  }

  void back() {
    if (session.isNotEmpty) {
      if (section == _Section.review) {
        visit(_Section.desk);
      } else if (section == _Section.errors) {
        visit(_Section.errors);
      } else {
        home();
      }
    } else if (topic != null) {
      choose(null);
    } else {
      visit(_Section.desk);
    }
  }

  TermCard get current => session[index];
  Map get records => widget.progress.putIfAbsent('termsV2', () => {});
  int get learned => cards
      .where((card) => (records[card.id] as Map?)?['correct'] == true)
      .length;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final raw = allTerms;
      final loaded = raw
          .map((item) => TermCard(Map<String, dynamic>.from(item)))
          .toList();
      if (!mounted) return;
      setState(() {
        cards = loaded;
        byId.addEntries(loaded.map((c) => MapEntry(c.id, c)));
        loading = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          error = 'Не удалось открыть карточки. Попробуй ещё раз.';
        });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void start(List<TermCard> items, {int? packIndex}) {
    setState(() {
      session = List.of(items);
      pack = packIndex;
      index = 0;
      correct = 0;
      selected = null;
      finished = false;
      mistakes.clear();
      studying = section == _Section.topics && (records[current.id] as Map?)?['lessonEdition'] != 2;
      choices = List.of(current.options)..shuffle(Random());
    });
    top();
  }

  void top() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void refreshPairPractice() => setState(() {});

  void answer(TermOption option) {
    if (selected != null) return;
    final ok = option.id == current.id;
    HapticFeedback.selectionClick();
    setState(() {
      selected = option;
      if (ok) {
        correct++;
      } else {
        mistakes.add(current);
        pairReview.record(current.id, option.id);
      }
      final previous = records[current.id] as Map? ?? {};
      records[current.id] = {
        ...previous,
        ...reviewAfterAnswer(previous, ok, DateTime.now()),
        'correct': ok,
        'lessonEdition': 2,
        'attempts': (previous['attempts'] as num? ?? 0) + 1,
      };
      widget.progress['total'] = (widget.progress['total'] as num? ?? 0) + 1;
      if (ok)
        widget.progress['good'] = (widget.progress['good'] as num? ?? 0) + 1;
      widget.onSave();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && feedbackKey.currentContext != null) {
        Scrollable.ensureVisible(
          feedbackKey.currentContext!,
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 320),
          alignment: .1,
        );
      }
    });
  }

  void next() {
    if (selected == null) return;
    setState(() {
      if (index + 1 == session.length) {
        finished = true;
      } else {
        index++;
        selected = null;
        studying = section == _Section.topics && (records[current.id] as Map?)?['lessonEdition'] != 2;
      choices = List.of(current.options)..shuffle(Random());
      }
    });
    top();
  }

  void home() {
    setState(() {
      session = [];
      finished = false;
      selected = null;
    });
    top();
  }

  Widget button(
    String text,
    VoidCallback? callback, {
    bool secondary = false,
  }) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: callback,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        backgroundColor: secondary ? _surface : _accent,
        foregroundColor: secondary ? const Color(0xff282c1f) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
  Widget gap([double size = 16]) => SizedBox(height: size);
  Widget heading(String text) => Text(
    text,
    style: const TextStyle(
      color: const Color(0xff282c1f),
      fontSize: 34,
      height: 1.12,
      fontWeight: FontWeight.w800,
      letterSpacing: -.7,
    ),
  );
  Widget body(String text, {Color color = const Color(0xff282c1f)}) =>
      Text(text, style: TextStyle(color: color, fontSize: 16, height: 1.45));
  Widget panel(List<Widget> children, {Color color = _surface}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
  Widget topicArt(TermTopic topic) {
    // The first term remains stable when new tickets are appended to a topic.
    const cells = {
      105: 0,
      4: 1,
      9: 2,
      1: 3,
      20: 4,
      113: 5,
      36: 6,
      45: 7,
      137: 9,
      145: 10,
      71: 11,
      129: 12,
      81: 13,
    };
    final cell = cells[topic.numbers.first] ?? 8;
    const edge = 56.0;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: edge,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: OverflowBox(
            minWidth: 4 * edge,
            maxWidth: 4 * edge,
            minHeight: 4 * edge,
            maxHeight: 4 * edge,
            alignment: Alignment(
              -1 + (cell % 4) * 2 / 3,
              -1 + (cell ~/ 4) * 2 / 3,
            ),
            child: Image.asset('assets/trainer/topics.jpg', cacheWidth: (edge * 4 * MediaQuery.devicePixelRatioOf(context)).ceil(), fit: BoxFit.fill),
          ),
        ),
      ),
    );
  }

  List<Widget> library() {
    final t = topic;
    if (t != null) {
      final items = topicCards(t);
      final errors = items
          .where((c) => (records[c.id] as Map?)?['correct'] == false)
          .toList();
      return [
        heading(t.title),
        gap(6),
        body(t.subtitle, color: _muted),
        gap(18),
        for (int i = 0; i < items.length; i += 4)
          ticket(items.sublist(i, min(i + 4, items.length)), i ~/ 4),
        if (errors.isNotEmpty)
          button(
            'Повторить ошибки · ${errors.length}',
            () => start(errors),
            secondary: true,
          ),
      ];
    }
    if (section == _Section.desk) return dashboard();
    if (section == _Section.errors) return errorLibrary();
    return [
      heading('Тематические билеты'),
      gap(6),
      body('Выбери тему. В каждом билете четыре вопроса.', color: _muted),
      gap(10),
      for (final (i, t) in termTopics.indexed) ...[
        if (const {0, 4, 9}.contains(i))
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 12, 2, 10),
            child: Text(
              i == 0
                  ? '1 · Первые понятия'
                  : i == 4
                  ? '2 · Код и данные'
                  : '3 · Системы и команда',
              style: const TextStyle(
                color: _green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: progressCard(topicCards(t).where(known).length, t.numbers.length, () => choose(t), Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    topicArt(t),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          gap(3),
                          Text(
                            'Билетов: ${t.numbers.length ~/ 4}   ·   Освоено: ${topicCards(t).where(known).length}/${t.numbers.length}',
                            style: const TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: _muted),
                  ],
                ),
              ),

          ),
        ),
      ],
    ];
  }

  Widget metric(String name, int done, int total) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$done из $total',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Color(0xff28372a),
              fontSize: 18,
              letterSpacing: -.6,
            ),
          ),
        ),
        gap(6),
        LinearProgressIndicator(
          value: total == 0 ? 0 : done / total,
          minHeight: 3,
          backgroundColor: const Color(0xffd9ddcf),
          color: _green,
          borderRadius: BorderRadius.circular(4),
        ),
        gap(5),
        Text(name, style: const TextStyle(fontSize: 12, color: _muted)),
      ],
    ),
  );

  List<Widget> dashboard() {
    int passed = 0, total = 0, topicsDone = 0;
    (TermTopic, int, List<TermCard>)? pending;
    for (final t in termTopics) {
      final items = topicCards(t);
      if (items.every(known)) topicsDone++;
      for (int start = 0; start < items.length; start += 4) {
        final batch = items.sublist(start, min(start + 4, items.length));
        total++;
        if (batch.every(known)) {
          passed++;
        } else {
          pending ??= (t, start ~/ 4, batch);
        }
      }
    }
    final first = termTopics.first;
    final pick = pending ?? (first, 0, topicCards(first).take(4).toList());
    final errors = cards.where(wrong).length;
    final number = pick.$2 + 1;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 17),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xff354737),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.terminal_rounded,
                size: 21,
                color: Color(0xffffc49c),
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Терминал 1С',
                style: TextStyle(
                  fontSize: 19,
                  letterSpacing: -.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xfff6f1e4),
          border: Border.all(color: const Color(0xffcbd3c0)),
          borderRadius: BorderRadius.circular(22),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 12, 4, 8),
                child: Row(
                  children: [
                    const Expanded(
                      flex: 5,
                      child: Text(
                        'Словарь\nразработчика',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontFamilyFallback: ['serif'],
                          fontWeight: FontWeight.w400,
                          color: Color(0xff293a2c),
                          height: 1.04,
                          fontSize: 27,
                          letterSpacing: -1.25,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: AspectRatio(
                        aspectRatio: 1.47,
                        child: Image.asset(
                          'assets/trainer/cover.webp',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const CustomPaint(painter: _TicketPress()),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: const Color(0xfff7f8ef),
                padding: const EdgeInsets.fromLTRB(17, 14, 17, 14),
                child: Row(
                  children: [
                    metric('Термины', learned, cards.length),
                    const SizedBox(width: 14),
                    metric('Билеты', passed, total),
                    const SizedBox(width: 14),
                    metric('Темы', topicsDone, termTopics.length),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      gap(22),
      const Text(
        'Тренировка',
        style: TextStyle(
          fontSize: 24,
          letterSpacing: -1,
          fontWeight: FontWeight.w800,
        ),
      ),
      gap(10),
      Material(
        color: const Color(0xffad461e),
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            section = _Section.topics;
            topic = pick.$1;
            start(pick.$3, packIndex: pick.$2);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pending == null
                            ? 'Повторить билет'
                            : records.isEmpty
                            ? 'Начать билет'
                            : 'Продолжить обучение',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      gap(4),
                      Text(
                        '${pick.$1.title} · Билет $number',
                        style: const TextStyle(
                          color: Color(0xffffe8d6),
                          fontSize: 13,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
      gap(10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: modeTile(
              'Темы',
              'Выбрать билет',
              Icons.grid_view_rounded,
              () => visit(_Section.topics),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: modeTile(
              'Мои ошибки',
              errors == 0 ? 'Пока пусто' : 'Повторить: $errors',
              Icons.replay_rounded,
              () => visit(_Section.errors),
            ),
          ),
        ],
      ),
      gap(10),
      reviewTile(),
      gap(10),
      Material(color: const Color(0xffffead3), borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias, child: ListTile(
          leading: const Icon(Icons.code_rounded, color: _accent),
          title: const Text('Синтаксис 1С', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('От строки до функции · ${widget.progress['syntaxCompleted'] ?? 0}/${lessons.length}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) =>
              SyntaxBranch(progress: widget.progress, onSave: widget.onSave)));
            if (mounted) setState(() {});
          },
        )),
    ];
  }

  Widget reviewTile() {
    final now = DateTime.now();
    final seen = cards.where((c) => records[c.id] is Map).toList();
    DateTime date(TermCard c) => nextReview(records[c.id] as Map) ?? DateTime(1970);
    seen.sort((a, b) => date(a).compareTo(date(b)));
    final due = seen.where((c) => !date(c).isAfter(now)).toList();
    final nextDate = seen.isEmpty ? null : date(seen.first);
    final detail = due.isNotEmpty
        ? 'К повторению: ${due.length} · До 4 за один раз'
        : nextDate == null ? 'Здесь появятся пройденные вопросы'
        : 'Следующее повторение · ${nextDate.day.toString().padLeft(2, '0')}.${nextDate.month.toString().padLeft(2, '0')}';
    return Material(
      color: const Color(0xffe6efd9),
      borderRadius: BorderRadius.circular(17),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xffcee0bb),
            child: Icon(Icons.event_repeat_rounded, color: _green)),
        title: const Text('Интервальное повторение', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(detail, style: const TextStyle(color: _muted)),
        trailing: due.isEmpty ? null : const Icon(Icons.arrow_forward_rounded, color: _green),
        onTap: due.isEmpty ? null : () {
          section = _Section.review;
          start(due.take(4).toList());
        },
      ),
    );
  }

  Widget modeTile(
    String title,
    String detail,
    IconData icon,
    VoidCallback tap,
  ) => Material(
    color: _surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xffd9dccf)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _green, size: 22),
            gap(8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -.35,
              ),
            ),
            gap(2),
            Text(detail, style: const TextStyle(color: _muted, fontSize: 12)),
          ],
        ),
      ),
    ),
  );
  List<Widget> errorLibrary() {
    final errors = cards.where(wrong).length;
    return [
      heading('Мои ошибки'),
      ...pairTiles(),
      gap(8),
      body(
        errors == 0
            ? 'Здесь появятся вопросы, на которые ты ответил неверно.'
            : 'Выбери тему для повторения. Верный ответ уберёт вопрос из этого списка.',
        color: _muted,
      ),
      gap(20),
      if (errors == 0)
        button('К темам', () => visit(_Section.topics))
      else
        for (final t in termTopics)
          if (topicCards(t).any(wrong))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: modeTile(
                t.title,
                'Вопросов для повторения: ${topicCards(t).where(wrong).length}',
                Icons.replay_rounded,
                () {
                  topic = t;
                  start(topicCards(t).where(wrong).toList());
                },
              ),
            ),
    ];
  }

  Widget progressCard(int done, int total, VoidCallback onTap, Widget child) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned.fill(child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: done / total,
            heightFactor: 1,
            child: const DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xffe0efcd), Color(0xffbddf9f)]),
              border: Border(right: BorderSide(color: Color(0xff94be76))),
            )),
          ),
        )),
        Material(type: MaterialType.transparency, child: InkWell(onTap: onTap, child: child)),
      ]),
    );
  }

  Widget ticket(List<TermCard> items, int n) {
    final done = items.where(known).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: progressCard(done, items.length, () => start(items, packIndex: n), Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Билет ${n + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    Text(
                      '$done / ${items.length}',
                      style: const TextStyle(color: _green),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right, color: _accent),
                  ],
                ),
                gap(8),
                Text(
                  items.map((c) => c.term).join(' · '),
                  style: const TextStyle(color: _muted, height: 1.4),
                ),
              ],
            ),
          ),

      ),
    );
  }

  void zoom(TermCard card, BuildContext thumbnail) {
    final box = thumbnail.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(box.size.center(Offset.zero));
    final initialWidth = box.size.width;
    final reducedMotion = MediaQuery.disableAnimationsOf(thumbnail);
    showGeneralDialog<void>(
      context: thumbnail,
      barrierDismissible: false,
      transitionDuration: reducedMotion ? Duration.zero : const Duration(milliseconds: 220),
      transitionBuilder: (context, animation, _, child) {
        final size = MediaQuery.sizeOf(context);
        final t = Curves.easeOutCubic.transform(animation.value);
        final startScale = (initialWidth / (2 * size.width)).clamp(0.1, 1.0).toDouble();
        return FadeTransition(
          opacity: animation,
          child: Transform.translate(
            offset: (origin - size.center(Offset.zero)) * (1 - t),
            child: Transform.scale(scale: startScale + (1 - startScale) * t, child: child),
          ),
        );
      },
      pageBuilder: (context, _, __) => Dialog.fullscreen(
        backgroundColor: _bg,
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Закрыть изображение',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Color(0xff282c1f)),
                  ),
                  const Expanded(
                    child: Text(
                      'Коснись снимка, чтобы вернуться',
                      style: TextStyle(color: _muted),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) => _ZoomedScreenshot(
                    card: card,
                    size: bounds.biggest,
                    onClose: () => Navigator.pop(context),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: body(card.screenTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget illustration(TermCard card) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        button: true,
        label: 'Увеличить снимок 1С',
        child: Builder(builder: (thumbnail) => InkWell(
          onTap: () => zoom(card, thumbnail),
          borderRadius: BorderRadius.circular(20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 1200 / 612,
              child: Image.asset(
                card.image,
                width: double.infinity,
                fit: BoxFit.contain,
                semanticLabel: 'Снимок 1С. ${card.screenTitle}',
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: _surface,
                  child: Center(child: Text('Изображение временно недоступно')),
                ),
              ),
            ),
          ),
        )),
      ),
      gap(7),
      if (selected != null)
        Text(
          card.screenTitle,
          style: const TextStyle(color: _muted, fontSize: 14, height: 1.35),
        ),
      gap(5),
      const Row(
        children: [
          Icon(Icons.zoom_in, color: _muted, size: 15),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Коснись снимка, чтобы увеличить',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      ),
    ],
  );
  Widget optionTile(TermOption option, int number) {
    final answered = selected != null;
    final right = option.id == current.id;
    final picked = option.id == selected?.id;
    final color = answered && right
        ? _green
        : answered && picked
        ? _red
        : _muted;
    return AnimatedContainer(
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: answered && right
            ? const Color(0xffe1efdc)
            : answered && picked
            ? const Color(0xfff8e3dc)
            : _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: answered && (right || picked)
              ? color
              : const Color(0xffe8e8da),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: answered ? null : () => answer(option),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                answered && (right || picked)
                    ? Icon(
                        right ? Icons.check_circle : Icons.cancel_outlined,
                        color: color,
                        size: 24,
                      )
                    : Text(
                        String.fromCharCode(1040 + number),
                        style: TextStyle(
                          color: color,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    option.text,
                    style: TextStyle(
                      color: answered && (right || picked)
                          ? color
                          : const Color(0xff282c1f),
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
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

  Widget exampleFigure(String example) {
    final parts = example.split('→');
    return panel([
      const Text('Пример', style: TextStyle(color: _green, fontWeight: FontWeight.bold)),
      gap(8),
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0) const Icon(Icons.arrow_forward_rounded, color: _green, size: 18),
            DecoratedBox(
              decoration: BoxDecoration(color: const Color(0xffe6efd9), borderRadius: BorderRadius.circular(9)),
              child: Padding(padding: const EdgeInsets.all(9), child: body(part.trim())),
            ),
          ],
        ]),
    ]);
  }

  void showTerm(bool value) {
    setState(() => studying = value);
    top();
  }

  List<Widget> question() => studying ? [
    body('Знакомство с термином · ${index + 1} из ${session.length}', color: _green),
    gap(16),
    heading(current.term),
    gap(10),
    body(current.definition),
    gap(16), panel([body(current.association)]),
    if (current.image.isNotEmpty) ...[gap(12), illustration(current)],
    gap(20),
    button('Проверить себя', () => showTerm(false)),
  ] : [
    Row(
      children: [
        Expanded(
          child: Text(
            'Вопрос ${index + 1} из ${session.length}',
            style: const TextStyle(color: _muted),
          ),
        ),
        Text(isWorkCase(current) ? 'Рабочая ситуация' : current.lesson == 0 ? 'Терминология' : 'Урок ${current.lesson}', style: const TextStyle(color: _muted)),
      ],
    ),
    gap(10),
    Row(
      children: List.generate(
        session.length,
        (n) => Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 5),
            height: 5,
            decoration: BoxDecoration(
              color: n < index
                  ? _green
                  : n == index
                  ? _accent
                  : const Color(0xffd7d8c8),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    ),
    gap(24),

    Text(
      current.question,
      style: const TextStyle(
        color: const Color(0xff282c1f),
        fontSize: 22,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
    ),
    gap(20),
    if (current.image.isNotEmpty)
      illustration(current)
    else
      exampleFigure(current.example!),
    gap(20),
    for (int n = 0; n < choices.length; n++) optionTile(choices[n], n),
    if (selected == null)
      TextButton(onPressed: () => showTerm(true), child: const Text('Вспомнить значение')),
    if (selected != null) ...[
      gap(6),
      Semantics(
        liveRegion: true,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(current.id),
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 280),
          builder: (_, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - value)),
              child: child,
            ),
          ),
          child: Container(
            key: feedbackKey,
            child: panel([
              Row(
                children: [
                  Icon(
                    selected!.id == current.id
                        ? Icons.check_circle_rounded
                        : Icons.lightbulb_outline,
                    color: selected!.id == current.id ? _green : _red,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      selected!.id == current.id ? 'Верно!' : 'Почему ответ не подошёл',
                      style: TextStyle(
                        color: selected!.id == current.id ? _green : _red,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              gap(14),
              if (selected!.id != current.id) ...[
                body('Твой ответ — ${selected!.text}', color: _red),
                gap(8),
                body(selected!.explanation, color: _muted),
                if (pairReview.available(pairReview.key(current.id, selected!.id), DateTime.now()))
                  TextButton.icon(
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('Различить на примерах'),
                    onPressed: () => openPair(current.id, selected!.id),
                  ),
                gap(16),
              ],
              body('Правильный ответ — ${current.term}.'),
              gap(6), body(current.hint),
              gap(14),
              const Text('Как запомнить', style: TextStyle(color: _accent, fontWeight: FontWeight.w700)),
              gap(5), body(current.association),
              if (current.english != null) ...[gap(8), body('По-английски — ${current.english}', color: _muted)],
            ]),
          ),
        ),
      ),
      if (_saleSpots.containsKey(current.id))
        _ScreenshotTask(key: ValueKey(current.id), spot: _saleSpots[current.id]!),
    ],
  ];
  List<Widget> result() => [
    gap(18),
    Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xffe1efdc),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.task_alt_rounded, color: _green, size: 58),
      ),
    ),
    gap(26),
    heading(
      correct == session.length ? 'Все ответы верные!' : 'Тренировка завершена',
    ),
    gap(12),
    body('С первой попытки — $correct из ${session.length}.', color: _muted),
    gap(24),
    for (final card in session)
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(
              mistakes.contains(card) ? Icons.replay : Icons.check_circle,
              color: mistakes.contains(card) ? _red : _green,
            ),
            const SizedBox(width: 12),
            Expanded(child: body(card.term)),
          ],
        ),
      ),
    gap(18),
    if (mistakes.isNotEmpty) ...[
      button(
        'Повторить ошибки · ${mistakes.length}',
        () => start(List.of(mistakes)),
      ),
      gap(10),
    ],
    if (pack != null && (pack! + 1) * 4 < topic!.numbers.length) ...[
      button(
        'Следующий билет',
        () => start(
          topicCards(topic!).skip((pack! + 1) * 4).take(4).toList(),
          packIndex: pack! + 1,
        ),
      ),
      gap(10),
    ],
    button(
      section == _Section.review ? 'На главную' : section == _Section.errors ? 'К моим ошибкам' : 'К билетам темы',
      back,
      secondary: true,
    ),
  ];
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: session.isEmpty && topic == null && section == _Section.desk,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) back();
    },
    child: Scaffold(
      backgroundColor: _bg,
      appBar: topic == null && section == _Section.desk
          ? null
          : AppBar(
              backgroundColor: _bg,
              foregroundColor: const Color(0xff282c1f),
              scrolledUnderElevation: 0,
              leading: IconButton(
                tooltip: 'Назад',
                icon: const Icon(Icons.arrow_back),
                onPressed: back,
              ),
              title: Text(
                session.isNotEmpty
                    ? (topic?.title ?? 'Интервальное повторение')
                    : section == _Section.errors
                    ? 'Повторение'
                    : topic == null
                    ? 'Тренировка'
                    : 'Темы',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: loading
                ? const Center(child: CircularProgressIndicator(color: _accent))
                : error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        body(error!),
                        gap(),
                        button('Попробовать ещё раз', load),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ListView(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                          children: session.isEmpty
                              ? library()
                              : [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: finished ? result() : question(),
                                  ),
                                ],
                        ),
                      ),
                      if (session.isNotEmpty && !finished && selected != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                          child: button(
                            index + 1 == session.length
                                ? 'Показать результат'
                                : 'Дальше',
                            next,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );
}

class _ZoomedScreenshot extends StatefulWidget {
  final TermCard card;
  final Size size;
  final VoidCallback onClose;

  const _ZoomedScreenshot({
    required this.card,
    required this.size,
    required this.onClose,
  });

  @override
  State<_ZoomedScreenshot> createState() => _ZoomedScreenshotState();
}

class _ZoomedScreenshotState extends State<_ZoomedScreenshot> {
  late final TransformationController controller =
      TransformationController(centeredZoom(widget.size));

  Matrix4 centeredZoom(Size size) => Matrix4.diagonal3Values(2, 2, 1)
    ..setTranslationRaw(-size.width / 2, -size.height / 2, 0);

  @override
  void didUpdateWidget(_ZoomedScreenshot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.size != oldWidget.size) {
      controller.value = centeredZoom(widget.size);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onClose,
    child: InteractiveViewer(
      transformationController: controller,
      minScale: 1,
      maxScale: 5,
      child: Center(
        child: Image.asset(
          widget.card.image,
          fit: BoxFit.contain,
          semanticLabel: 'Окно 1С. ${widget.card.screenTitle}',
        ),
      ),
    ),
  );
}
