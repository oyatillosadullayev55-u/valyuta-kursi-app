import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Ro'yxatlar uchun kichik chiziqli grafik.
class Sparkline extends StatelessWidget {
  const Sparkline({
    required this.values,
    required this.color,
    super.key,
    this.size = const Size(64, 32),
  });

  final List<double> values;
  final Color color;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: size, painter: _SparklinePainter(values, color)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count < 2) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final range = high == low ? 1.0 : high - low;

    final path = Path();
    for (var i = 0; i < count; i++) {
      final x = size.width * i / (count - 1);
      final y = size.height * (1 - (values[i] - low) / range);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.color != color || !listEquals(old.values, values);
}
