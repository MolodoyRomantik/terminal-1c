part of 'terminology.dart';

// Coordinates refer to the untrimmed 800 × 565 screenshot of the sale.
const _saleRegions = [
  (point: Offset(.28, .185), label: 'Команда «Записать»',
    meaning: 'Эта команда сохраняет документ.'),
  (point: Offset(.24, .425), label: 'Поле «Покупатель»',
    meaning: 'Это общий реквизит продажи. Он относится сразу ко всем строкам.'),
  (point: Offset(.65, .765), label: 'Строки товаров',
    meaning: 'В таблице у каждого товара свои цена, количество и сумма.'),
  (point: Offset(.42, .036), label: 'Заголовок документа',
    meaning: 'Здесь видны вид документа, его номер и дата.'),
];

typedef _SaleSpot = ({String prompt, int answer});
const Map<String, _SaleSpot> _saleSpots = {
  'T16': (prompt: 'Где видно, какой документ открыт, его номер и дату?', answer: 3),
  'T17': (prompt: 'Где в шапке продажи выбирают покупателя для всей накладной?', answer: 1),
  'T18': (prompt: 'Найди табличную часть, где у каждого товара своё количество.', answer: 2),
  'T19': (prompt: 'Какой командой можно сохранить продажу без проведения?', answer: 0),
};

class _ScreenshotTask extends StatefulWidget {
  const _ScreenshotTask({super.key, required this.spot});
  final _SaleSpot spot;

  @override
  State<_ScreenshotTask> createState() => _ScreenshotTaskState();
}

class _ScreenshotTaskState extends State<_ScreenshotTask> {
  int? selected;
  bool get solved => selected == widget.spot.answer;

  void choose(int index) {
    if (!solved) setState(() => selected = index);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Найди на снимке', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(widget.spot.prompt),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 800 / 565,
            child: LayoutBuilder(builder: (context, size) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset('assets/terminology/dokumenty-8.png',
                      fit: BoxFit.fill, semanticLabel: 'Открытый документ продажи в 1С'),
                  ),
                  for (var i = 0; i < _saleRegions.length; i++)
                    Positioned(
                      left: (_saleRegions[i].point.dx * size.maxWidth - 22)
                          .clamp(0, max(0.0, size.maxWidth - 44)).toDouble(),
                      top: (_saleRegions[i].point.dy * size.maxHeight - 22)
                          .clamp(0, max(0.0, size.maxHeight - 44)).toDouble(),
                      child: Semantics(
                        button: true,
                        label: 'Область ${i + 1}. ${_saleRegions[i].label}',
                        child: IconButton(
                          tooltip: _saleRegions[i].label,
                          onPressed: solved ? null : () => choose(i),
                          icon: CircleAvatar(
                            radius: 13,
                            backgroundColor: selected == i ? (solved ? _green : _red) : _accent,
                            child: Text('${i + 1}', style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
          const SizedBox(height: 6),
          if (selected == null)
            const Text('Коснись подходящей метки.', style: TextStyle(color: _muted))
          else
            Semantics(liveRegion: true, child: Text(
              '${solved ? 'Точно!' : 'Попробуй другую метку.'} ${_saleRegions[selected!].meaning}',
              style: TextStyle(color: solved ? _green : _red),
            )),
        ],
      ),
    );
  }
}
