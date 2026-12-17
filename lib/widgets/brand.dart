import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// LOLNYOL logo — bac burgundy ah + "L" + qalab orange ah
class LolLogo extends StatelessWidget {
  final double size;
  const LolLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: _BagPainter()));
}

class _BagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size sz) {
    final s = sz.width;
    // handle
    canvas.drawArc(
      Rect.fromLTWH(s * 0.30, s * 0.04, s * 0.40, s * 0.44),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = LC.burgundy
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.075
        ..strokeCap = StrokeCap.round,
    );
    // body
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.12, s * 0.27, s * 0.74, s * 0.68), Radius.circular(s * 0.12));
    canvas.drawRRect(body, Paint()..color = LC.burgundy);
    // white cut (right side of bag)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.62, s * 0.27, s * 0.06, s * 0.68), Radius.circular(s * 0.02)),
      Paint()..color = Colors.white,
    );
    // "L"
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'L',
        style: TextStyle(
          fontSize: s * 0.62,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          height: 1,
          foreground: Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05,
        ),
      ),
    )..layout();
    final o = Offset(s * 0.27, s * 0.36);
    tp.paint(canvas, o);
    final tp2 = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'L',
        style: TextStyle(
            fontSize: s * 0.62, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1, color: LC.black),
      ),
    )..layout();
    tp2.paint(canvas, o);
    // orange hook
    final hook = Path()
      ..moveTo(s * 0.70, s * 0.62)
      ..lineTo(s * 0.80, s * 0.62)
      ..lineTo(s * 0.80, s * 0.80)
      ..quadraticBezierTo(s * 0.80, s * 0.90, s * 0.68, s * 0.90)
      ..lineTo(s * 0.56, s * 0.90);
    canvas.drawPath(
      hook,
      Paint()
        ..color = LC.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.065
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// "LOLNYOL" — Y orange ah
class LolWordmark extends StatelessWidget {
  final double size;
  final Color color;
  const LolWordmark({super.key, this.size = 22, this.color = LC.black});

  @override
  Widget build(BuildContext context) => RichText(
        text: TextSpan(
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: color, letterSpacing: size * 0.04),
          children: const [
            TextSpan(text: 'LOLN'),
            TextSpan(text: 'Y', style: TextStyle(color: LC.orange)),
            TextSpan(text: 'OL'),
          ],
        ),
      );
}

class LolTagline extends StatelessWidget {
  final double size;
  final Color color;
  const LolTagline({super.key, this.size = 11, this.color = LC.black});

  @override
  Widget build(BuildContext context) => RichText(
        text: TextSpan(
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w600, color: color, letterSpacing: size * 0.18),
          children: const [
            TextSpan(text: 'EVERYTHING '),
            TextSpan(text: 'IN ONE', style: TextStyle(color: LC.orange)),
            TextSpan(text: ' PLACE.'),
          ],
        ),
      );
}

class LolBrandBlock extends StatelessWidget {
  final double logo;
  const LolBrandBlock({super.key, this.logo = 92});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LolLogo(size: logo),
          const SizedBox(height: 10),
          LolWordmark(size: logo * 0.36),
          const SizedBox(height: 6),
          LolTagline(size: logo * 0.12),
        ],
      );
}
