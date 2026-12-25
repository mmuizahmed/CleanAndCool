import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Offline illustration shared by the map, manual pin and mission. Its roads
/// are deliberately schematic. It never reads or publishes a user's position.
class VenueMap extends StatelessWidget {
  const VenueMap({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
        child: CustomPaint(painter: _Streets(), child: SizedBox.expand()),
      );
}

class _Streets extends CustomPainter {
  const _Streets();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(const Color(0xffedeae5), BlendMode.srcOver);
    final scale = math.max(size.width / 400, size.height / 780);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.rotate(-.27);

    final rand = math.Random(191);
    final paint = Paint();
    void block(Rect r, int color, [double radius = 3]) => canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(radius)),
          paint..color = Color(color),
        );
    void road(Path path, double width, int color) {
      canvas.drawPath(
          path,
          Paint()
            ..strokeWidth = width
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke
            ..color = Color(color));
    }

    for (var i = -6; i <= 5; i++) {
      for (var j = -11; j <= 10; j++) {
        final x = i * 82.0, y = j * 48.0;
        final park = rand.nextInt(9) == 1 || (i == -2 && j == 1);
        final r = Rect.fromLTWH(x + 2, y + 2, 78, 44);
        block(r, park ? 0xffb6e7a4 : 0xffeeece9, 5);
        if (park) {
          for (var t = 0; t < 9; t++) {
            canvas.drawCircle(
                Offset(x + 7 + rand.nextDouble() * 66,
                    y + 7 + rand.nextDouble() * 34),
                2.5 + rand.nextDouble() * 3,
                paint..color = const Color(0xff9bd994));
          }
        } else {
          for (var k = 0; k < 4; k++) {
            for (var s = 0; s < 2; s++) {
              block(
                  Rect.fromLTWH(x + 6 + k * 18, y + 6 + s * 19,
                      10 + rand.nextDouble() * 6, 10 + rand.nextDouble() * 6),
                  0xffe2e0dd,
                  1.2);
            }
          }
        }
      }
    }
    for (int i = -10; i <= 10; i++) {
      road(
          Path()
            ..moveTo(-490, i * 48)
            ..lineTo(490, i * 48),
          i % 3 == 0 ? 8 : 4,
          0xffffffff);
      road(
          Path()
            ..moveTo(i * 82, -490)
            ..lineTo(i * 82, 490),
          i % 3 == 0 ? 8 : 4,
          0xffffffff);
    }
    // Playing fields and a tree-lined, curving blue channel.
    block(const Rect.fromLTWH(-160, -138, 154, 88), 0xffa8e298, 8);
    block(const Rect.fromLTWH(-145, -128, 103, 65), 0xff91d28c);
    final line = Paint()
      ..color = const Color(0xffd3f3c4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRect(const Rect.fromLTWH(-139, -122, 90, 53), line);
    canvas.drawCircle(const Offset(-94, -95.5), 9, line);
    canvas.drawLine(const Offset(-94, -122), const Offset(-94, -69), line);
    final water = Path()
      ..moveTo(390, -495)
      ..cubicTo(260, -270, 117, -190, 174, -64)
      ..cubicTo(220, 41, 88, 85, 103, 204)
      ..quadraticBezierTo(90, 330, -26, 500);
    road(water, 58, 0xffbae8ae);
    road(water, 33, 0xff91d4fa);
    final main = Path()
      ..moveTo(-510, -290)
      ..lineTo(-126, -19)
      ..quadraticBezierTo(-86, 10, -40, 31)
      ..lineTo(454, 300);
    final cross = Path()
      ..moveTo(-370, 470)
      ..lineTo(-61, 22)
      ..lineTo(265, -480);
    for (final path in [main, cross]) {
      road(path, 17, 0xffd6d2cb);
      road(path, 15, 0xffffffff);
      road(path, 2, 0xffffd392);
    }
    canvas.drawCircle(const Offset(-61, 22), 19, paint..color = Colors.white);
    canvas.drawCircle(
        const Offset(-61, 22), 12, paint..color = const Color(0xffa7df97));
    canvas.drawCircle(
        const Offset(-61, 22), 7, paint..color = const Color(0xff88cf86));
    void label(String name, double x, double y, double angle,
        {bool area = false}) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final p = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: name,
            style: TextStyle(
                color: area ? const Color(0xff898a94) : const Color(0xff74747b),
                fontSize: area ? 12 : 9,
                letterSpacing: area ? 1.2 : .1,
                fontWeight: FontWeight.w600,
                shadows: const [
                  Shadow(color: Colors.white, blurRadius: 3),
                  Shadow(color: Colors.white, blurRadius: 2)
                ]),
          ))
        ..layout();
      p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
      p.dispose();
      canvas.restore();
    }

    label('NORTH NAZIMABAD', 32, -147, .27, area: true);
    label('BLOCK  H', -108, 161, .27, area: true);
    label('BLOCK  F', -130, -263, .27, area: true);
    label('East Avenue', 65, 88, .5);
    label('Central Road', -153, 155, -.97);
    label('Park Lane', -140, -28, .61);
    label('Main Rd', -8, -61, -1);
    label('Market Street', -37, 240, 0);
  }

  @override
  bool shouldRepaint(_Streets oldDelegate) => false;
}
