part of 'explore_page.dart';

class _Mascot extends StatelessWidget {
  const _Mascot({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Open My Circle',
      button: true,
      child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
              width: 144,
              height: 128,
              child: Stack(alignment: Alignment.bottomCenter, children: [
                for (final w in [133.0, 98.0])
                  Positioned(
                      bottom: (133 - w) * .2,
                      child: Container(
                          width: w,
                          height: w * .41,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.all(
                                  Radius.elliptical(w * .5, w * .205)),
                              border:
                                  Border.all(width: 2.4, color: Colors.white),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x9076ff83),
                                    blurRadius: 12,
                                    spreadRadius: 6)
                              ]))),
                Positioned(
                    bottom: 18,
                    child: Container(
                        width: 66,
                        height: 15,
                        decoration: const BoxDecoration(
                            borderRadius:
                                BorderRadius.all(Radius.elliptical(33, 8)),
                            boxShadow: [
                              BoxShadow(color: Colors.black54, blurRadius: 7)
                            ]))),
                Positioned(
                    bottom: 20,
                    child: Image.asset('lib/core/art/mascot.png',
                        width: 112,
                        height: 107,
                        cacheWidth: 380,
                        excludeFromSemantics: true)),
              ]))));
}

enum _Kind { water, shade, bag, flag }

class _Pin extends StatelessWidget {
  const _Pin({required this.kind, required this.label, required this.onTap});
  final _Kind kind;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final big = kind == _Kind.bag;
    final flag = kind == _Kind.flag;
    return Semantics(
        label: label,
        button: true,
        child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
                width: big ? 76 : 62,
                height: big
                    ? 103
                    : flag
                        ? 83
                        : 107,
                child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                          bottom: big || flag ? 0 : 24,
                          child: Container(
                              width: big ? 61 : 36,
                              height: big ? 20 : 12,
                              decoration: BoxDecoration(
                                  color: big
                                      ? const Color(0x66baff00)
                                      : Colors.black38,
                                  borderRadius: const BorderRadius.all(
                                      Radius.elliptical(31, 11)),
                                  border: Border.all(
                                      color: Colors.white, width: 2.5),
                                  boxShadow: [
                                    BoxShadow(
                                        color: big
                                            ? AppColors.saffron
                                            : Colors.black38,
                                        blurRadius: 8,
                                        spreadRadius: 2)
                                  ]))),
                      Positioned(
                          bottom: big
                              ? 10
                              : flag
                                  ? 6
                                  : 30,
                          child: CustomPaint(
                              painter: _PinPainter(kind),
                              size: big
                                  ? const Size(66, 89)
                                  : const Size(47, 65))),
                      if (big)
                        const Positioned(
                            top: 54,
                            child: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(15))),
                                child: Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    child: Text('View',
                                        style: TextStyle(
                                            fontSize: 12,
                                            height: 1,
                                            fontWeight: FontWeight.w900))))),
                      if (!flag && !big)
                        Positioned(
                            top: 82,
                            child: DecoratedBox(
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(12)),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.black26, blurRadius: 4)
                                    ]),
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    child: Text(label,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                            height: 1.15))))),
                    ]))));
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.kind);
  final _Kind kind;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 64, size.height / 88);
    void draw(Path path, List<Color> colors, {double border = 0}) {
      final area = path.getBounds();
      if (border > 0) {
        c.drawShadow(path, Colors.black87, 5, false);
        c.drawPath(
            path,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = border
              ..strokeJoin = StrokeJoin.round);
      }
      c.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(
                    center: const Alignment(-.5, -.6),
                    radius: 1.1,
                    colors: colors)
                .createShader(area));
    }

    if (kind == _Kind.flag) {
      draw(
          Path()
            ..moveTo(19, 86)
            ..lineTo(19, 6)
            ..quadraticBezierTo(21, 2, 26, 5)
            ..lineTo(60, 20)
            ..quadraticBezierTo(67, 24, 60, 28)
            ..lineTo(25, 44)
            ..lineTo(25, 86)
            ..close(),
          const [Color(0xffffcf34), Color(0xfff57000)],
          border: 6);
      return;
    }
    final base = Path()
      ..moveTo(32, 88)
      ..cubicTo(25, 68, 1, 54, 1, 31)
      ..cubicTo(1, -10, 63, -10, 63, 31)
      ..cubicTo(63, 54, 39, 68, 32, 88)
      ..close();
    draw(
        base,
        switch (kind) {
          _Kind.water => const [Color(0xff43caff), Color(0xff006dcf)],
          _Kind.shade => const [Color(0xff24c353), Color(0xff006445)],
          _ => const [Color(0xfff3ff64), Color(0xffd6fc00)]
        },
        border: 5);
    switch (kind) {
      case _Kind.bag:
        draw(
            Path()
              ..moveTo(32, 18)
              ..cubicTo(18, 18, 5, 45, 20, 45)
              ..quadraticBezierTo(32, 49, 45, 45)
              ..cubicTo(59, 44, 45, 18, 32, 18)
              ..close(),
            const [Color(0xff9d9fa9), Color(0xff3f414b), Color(0xff121319)]);
        draw(
            Path()
              ..moveTo(30, 20)
              ..lineTo(23, 10)
              ..lineTo(29, 8)
              ..lineTo(32, 11)
              ..lineTo(39, 7)
              ..lineTo(43, 11)
              ..lineTo(34, 20)
              ..close(),
            const [Color(0xff626875), Color(0xff171826)]);
        c.drawLine(
            const Offset(28, 19),
            const Offset(36, 19),
            Paint()
              ..color = const Color(0xff171820)
              ..strokeWidth = 3);
        for (final x in [18.0, 26.0, 43.0]) {
          c.drawLine(
              const Offset(32, 21),
              Offset(x, 37),
              Paint()
                ..color = Colors.white24
                ..strokeWidth = 1.6);
        }
        break;
      case _Kind.water:
        draw(
            Path()
              ..moveTo(32, 9)
              ..cubicTo(27, 17, 14, 28, 16, 38)
              ..cubicTo(20, 54, 44, 54, 48, 38)
              ..cubicTo(50, 28, 37, 17, 32, 9),
            const [Color(0xffe4ffff), Color(0xff53e8ff), Color(0xff0090dd)],
            border: 2);
        c.drawOval(
            const Rect.fromLTWH(21, 30, 5, 10), Paint()..color = Colors.white);
        break;
      case _Kind.shade:
        c.drawLine(
            const Offset(32, 30),
            const Offset(32, 55),
            Paint()
              ..strokeWidth = 7
              ..color = const Color(0xff573a1b));
        draw(
            Path()
              ..moveTo(17, 22)
              ..cubicTo(20, 6, 44, 6, 47, 22)
              ..cubicTo(65, 26, 53, 52, 34, 43)
              ..cubicTo(12, 55, -1, 26, 17, 22),
            const [Color(0xffd3ff33), Color(0xff73ce1a), Color(0xff257a11)],
            border: 2);
        break;
      case _Kind.flag:
        break;
    }
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) => oldDelegate.kind != kind;
}
