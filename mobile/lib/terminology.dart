import 'term_topics.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _bg = Color(0xfff4f0e5);
const _surface = Color(0xfffffdf6);
const _accent = Color(0xffa43d13);
const _muted = Color(0xff60634f);
const _green = Color(0xff346342);
const _red = Color(0xff933b32);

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
  List<TermCard> topicCards(TermTopic t) {
    final byId = {for (final c in cards) c.id: c};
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

  void back() => session.isNotEmpty ? home() : choose(null);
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
      choices = List.of(current.options)..shuffle(Random());
    });
    top();
  }

  void top() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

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
      }
      final previous = records[current.id] as Map? ?? {};
      records[current.id] = {
        'correct': ok,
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
  static const glyphs = [
    Icons.desktop_windows_outlined,
    Icons.folder_copy_outlined,
    Icons.receipt_long_outlined,
    Icons.code_rounded,
    Icons.bug_report_outlined,
    Icons.layers_outlined,
    Icons.table_chart_outlined,
    Icons.sync_alt_rounded,
    Icons.fact_check_outlined,
  ];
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
    return [
      gap(12),
      heading('Словарь разработчика'),
      gap(6),
      body(
        'Начни с основ или выбери знакомую тему. В каждом билете четыре вопроса.',
        color: _muted,
      ),
      gap(20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xff364432),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 62,
              height: 62,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: learned / cards.length,
                      strokeWidth: 5,
                      color: const Color(0xffffaa70),
                      backgroundColor: const Color(0xff64705e),
                    ),
                  ),
                  const Icon(Icons.bookmark_outline, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$learned из ${cards.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'терминов с верным ответом',
                    style: TextStyle(color: Color(0xffe6eadb)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      gap(24),
      const Text(
        'Тематические билеты',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      gap(12),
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
          child: Material(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => choose(t),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 52,
                      decoration: BoxDecoration(
                        color: i.isEven
                            ? const Color(0xffe3e7d5)
                            : const Color(0xfffae4ce),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        platformTopics.contains(t)
                            ? glyphs[platformTopics.indexOf(t)]
                            : Icons.code_rounded,
                        color: i.isEven ? _green : _accent,
                      ),
                    ),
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
        ),
      ],
    ];
  }

  Widget ticket(List<TermCard> items, int n) {
    final done = items.where(known).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => start(items, packIndex: n),
          child: Padding(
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
      ),
    );
  }

  void zoom(TermCard card) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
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
                      'Увеличь двумя пальцами',
                      style: TextStyle(color: _muted),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: .5,
                  maxScale: 5,
                  child: Center(
                    child: Image.asset(
                      card.image,
                      fit: BoxFit.contain,
                      semanticLabel: 'Окно 1С. ${card.screenTitle}',
                    ),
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
        child: InkWell(
          onTap: () => zoom(card),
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
        ),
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
              'Снимок из документации 1С · увеличить',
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

  List<Widget> question() => [
    Row(
      children: [
        Expanded(
          child: Text(
            'Вопрос ${index + 1} из ${session.length}',
            style: const TextStyle(color: _muted),
          ),
        ),
        Text('Урок ${current.lesson}', style: const TextStyle(color: _muted)),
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
    if (current.example == null)
      illustration(current)
    else
      panel([
        const Text(
          'Пример',
          style: TextStyle(color: _green, fontWeight: FontWeight.bold),
        ),
        gap(5),
        body(current.example!),
      ]),
    gap(20),
    for (int n = 0; n < choices.length; n++) optionTile(choices[n], n),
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
                      selected!.id == current.id ? 'Верно!' : 'Давай разберём',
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
                gap(16),
              ],
              body('Здесь подходит «${current.term}».'),
              gap(8),
              body(current.hint),
              gap(16),
              Text(
                current.english == null
                    ? 'Как запомнить'
                    : 'Как говорят в команде',
                style: TextStyle(color: _accent, fontWeight: FontWeight.w700),
              ),
              gap(6),
              body(
                current.english == null ? current.association : ' — ',
                color: _muted,
              ),
            ]),
          ),
        ),
      ),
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
    button('К билетам темы', home, secondary: true),
  ];
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: session.isEmpty && topic == null,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) back();
    },
    child: Scaffold(
      backgroundColor: _bg,
      appBar: topic == null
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
                session.isEmpty ? 'Темы' : topic!.title,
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
