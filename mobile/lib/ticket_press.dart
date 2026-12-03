part of 'terminology.dart';

/// Two-ink illustration: a little desktop terminal feeding a punched ticket.
class _TicketPress extends CustomPainter {
  const _TicketPress();

  @override
  void paint(Canvas canvas, Size size) {
    const ink = Color(0xff303e30);
    const cream = Color(0xfffff7df);
    const orange = Color(0xfff18645);
    const sage = Color(0xffa4b397);
    canvas.save();
    canvas.scale(size.width / 230, size.height / 160);
    final pen = Paint()
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void stroke(Path path, Color color, [double width = 1.6]) {
      canvas.drawPath(
        path,
        pen
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );
    }

    void fill(Path path, Color color) {
      canvas.drawPath(path, Paint()..color = color);
      stroke(path, ink);
    }

    Path poly(List<Offset> points, {bool close = true}) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (close) path.close();
      return path;
    }

    void line(
      double x,
      double y,
      double x2,
      double y2, [
      Color color = ink,
      double width = 1.6,
    ]) {
      stroke(
        Path()
          ..moveTo(x, y)
          ..lineTo(x2, y2),
        color,
        width,
      );
    }

    canvas.drawOval(
      const Rect.fromLTWH(17, 125, 198, 18),
      Paint()..color = const Color(0xffc7cfbc),
    );
    // Cast-iron orange foot, the platen and its folded concertina feed.
    fill(
      poly(const [
        Offset(32, 107),
        Offset(139, 96),
        Offset(199, 109),
        Offset(188, 119),
        Offset(57, 135),
        Offset(32, 126),
      ]),
      orange,
    );
    fill(
      poly(const [
        Offset(32, 107),
        Offset(135, 91),
        Offset(199, 109),
        Offset(59, 127),
      ]),
      cream,
    );
    line(59, 127, 59, 135);
    for (var i = 0; i < 5; i++) {
      line(44 + i * 4, 116 + i * .75, 46 + i * 4, 120 + i * .75);
    }
    fill(
      poly(const [
        Offset(48, 46),
        Offset(67, 35),
        Offset(138, 31),
        Offset(150, 41),
        Offset(145, 91),
        Offset(131, 101),
        Offset(53, 106),
      ]),
      sage,
    );
    fill(
      poly(const [
        Offset(48, 46),
        Offset(132, 40),
        Offset(131, 101),
        Offset(53, 106),
      ]),
      cream,
    );
    line(132, 40, 141, 34);
    line(132, 40, 131, 101);
    final screen = Path()
      ..moveTo(59, 53)
      ..lineTo(121, 49)
      ..quadraticBezierTo(125, 49, 124, 53)
      ..lineTo(123, 76)
      ..quadraticBezierTo(123, 80, 119, 80)
      ..lineTo(62, 85)
      ..quadraticBezierTo(59, 85, 59, 82)
      ..close();
    fill(screen, ink);
    stroke(
      poly(const [
        Offset(70, 61),
        Offset(77, 66),
        Offset(71, 73),
      ], close: false),
      const Color(0xffedb27e),
      2.5,
    );
    line(83, 72, 93, 71, cream, 2.4);
    for (var i = 0; i < 4; i++) {
      line(65.0 + 4 * i, 93, 65.0 + 4 * i, 97);
    }
    canvas.drawCircle(const Offset(117, 90), 3, Paint()..color = orange);
    line(83, 104, 161, 96, ink, 3.8);
    final ticket = Path()
      ..moveTo(83, 103)
      ..lineTo(153, 95)
      ..quadraticBezierTo(163, 94, 174, 103)
      ..lineTo(189, 117)
      ..quadraticBezierTo(200, 127, 208, 122)
      ..quadraticBezierTo(204, 137, 190, 139)
      ..lineTo(137, 146)
      ..quadraticBezierTo(129, 147, 122, 140)
      ..lineTo(99, 114)
      ..quadraticBezierTo(92, 105, 83, 103)
      ..close();
    fill(ticket, cream);
    line(113, 111, 155, 106, sage);
    line(116, 115, 148, 111, sage);
    stroke(
      poly(const [
        Offset(136, 127),
        Offset(143, 132),
        Offset(155, 118),
      ], close: false),
      orange,
      4,
    );
    for (var i = 0; i < 7; i++) {
      line(
        158 + i * 3.4,
        101 + i * 3.2,
        159.5 + i * 3.4,
        102.4 + i * 3.2,
        sage,
        1,
      );
    }
    // Registration marks give the illustration a printed workbook finish.
    for (final p in const [Offset(27, 65), Offset(183, 54)]) {
      line(p.dx - 4, p.dy, p.dx + 4, p.dy, sage, 1);
      line(p.dx, p.dy - 4, p.dx, p.dy + 4, sage, 1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TicketPress oldDelegate) => false;
}
