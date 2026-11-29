import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';

/// Aylana (donut) diagramma. [center] o'rtasiga qo'yiladi.
class DonutChart extends StatelessWidget {
  const DonutChart({
    required this.values,
    required this.colors,
    super.key,
    this.size = 130,
    this.center,
  });

  final List<double> values;
  final List<Color> colors;
  final double size;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      // Birinchi ko'rinishda soat yo'nalishida to'ladi.
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.of(context, Motion.extraLong),
        curve: Motion.standard,
        builder: (context, progress, child) => CustomPaint(
          painter: _DonutPainter(values, colors, progress),
          child: child,
        ),
        child: Center(child: center),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.progress);

  final List<double> values;
  final List<Color> colors;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, v) => sum + v);
    if (total <= 0) return;

    final stroke = size.width * 0.18;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * progress;
      if (sweep <= 0) continue;
      final gap = values.length > 1 && sweep > 0.08 ? 0.04 : 0.0;
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      !listEquals(old.values, values) ||
      !listEquals(old.colors, colors);
}
