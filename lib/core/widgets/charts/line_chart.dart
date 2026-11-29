import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';

/// Bosib yoki surib qiymatni ko'rish mumkin bo'lgan chiziqli grafik.
class LineChart extends StatefulWidget {
  const LineChart({
    required this.points,
    super.key,
    this.dateLabel = formatDayMonth,
  });

  final List<ChartPoint> points;
  final String Function(DateTime) dateLabel;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart>
    with SingleTickerProviderStateMixin {
  int? _selected;

  /// Chiziq chapdan o'ngga "chiziladi".
  late final _reveal = AnimationController(
    vsync: this,
    duration: Motion.extraLong,
  );
  late final _progress = _reveal.drive(CurveTween(curve: Motion.standard));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reveal.isDismissed) _play();
  }

  @override
  void didUpdateWidget(LineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.points, widget.points)) {
      _selected = null;
      _play();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  void _play() {
    if (Motion.isReduced(context)) {
      _reveal.value = 1;
    } else {
      _reveal.forward(from: 0);
    }
  }

  void _select(double dx, double width) {
    final count = widget.points.length;
    final plotWidth = width - _ChartPainter.side * 2;
    if (plotWidth <= 0) return;
    final fraction = ((dx - _ChartPainter.side) / plotWidth).clamp(0.0, 1.0);
    final index = (fraction * (count - 1)).round();
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.length < 2) return const SizedBox.shrink();
    final cs = context.colors;
    final first = points.first;
    final last = points.last;

    return Semantics(
      label:
          'Grafik. ${widget.dateLabel(first.date)}: '
          '${formatNumber(first.value)}, '
          '${widget.dateLabel(last.date)}: ${formatNumber(last.value)}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(d.localPosition.dx, width),
            onHorizontalDragStart: (d) => _select(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) => _select(d.localPosition.dx, width),
            child: CustomPaint(
              size: Size.infinite,
              painter: _ChartPainter(
                progress: _progress,
                points: points,
                selected: _selected ?? points.length - 1,
                dateLabel: widget.dateLabel,
                line: cs.primary,
                onLine: cs.onPrimary,
                grid: cs.outlineVariant,
                label: cs.onSurfaceVariant,
                surface: cs.surface,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.progress,
    required this.points,
    required this.selected,
    required this.dateLabel,
    required this.line,
    required this.onLine,
    required this.grid,
    required this.label,
    required this.surface,
  }) : super(repaint: progress);

  final Animation<double> progress;

  static const side = 8.0;
  static const _top = 36.0;
  static const _bottom = 24.0;

  final List<ChartPoint> points;
  final int selected;
  final String Function(DateTime) dateLabel;
  final Color line, onLine, grid, label, surface;

  @override
  void paint(Canvas canvas, Size size) {
    final count = points.length;
    final width = size.width - side * 2;
    final height = size.height - _top - _bottom;
    if (width <= 0 || height <= 0) return;

    var low = points.first.value;
    var high = low;
    for (final p in points) {
      low = math.min(low, p.value);
      high = math.max(high, p.value);
    }
    var padding = (high - low) * 0.12;
    if (padding == 0) padding = high.abs() * 0.01 + 1;
    low -= padding;
    high += padding;

    double x(int i) => side + width * i / (count - 1);
    double y(double v) => _top + height * (1 - (v - low) / (high - low));

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k < 3; k++) {
      final gy = _top + height * k / 2;
      canvas.drawLine(
        Offset(side, gy),
        Offset(size.width - side, gy),
        gridPaint,
      );
      final value = high - (high - low) * k / 2;
      _paintText(canvas, formatNumber(value), Offset(side + 2, gy - 14));
    }

    final path = Path()..moveTo(x(0), y(points.first.value));
    for (var i = 1; i < count; i++) {
      final x0 = x(i - 1), y0 = y(points[i - 1].value);
      final x1 = x(i), y1 = y(points[i].value);
      final middle = (x0 + x1) / 2;
      path.cubicTo(middle, y0, middle, y1, x1, y1);
    }

    final reveal = progress.value;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, side + width * reveal + 3, size.height));
    final area = Path.from(path)
      ..lineTo(x(count - 1), _top + height)
      ..lineTo(x(0), _top + height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.32), line.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, _top, size.width, height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    final dateY = size.height - 18;
    _paintText(canvas, dateLabel(points.first.date), Offset(side, dateY));
    _paintText(
      canvas,
      dateLabel(points.last.date),
      Offset(size.width - side, dateY),
      alignRight: true,
    );

    // Tanlangan nuqta chiziq to'liq chizilgandan keyin chiqadi.
    if (reveal < 1) return;
    final index = selected.clamp(0, count - 1);
    final point = points[index];
    final sx = x(index);
    final sy = y(point.value);
    canvas.drawLine(
      Offset(sx, _top),
      Offset(sx, _top + height),
      Paint()
        ..color = line.withValues(alpha: 0.5)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(Offset(sx, sy), 6.5, Paint()..color = surface);
    canvas.drawCircle(Offset(sx, sy), 4.5, Paint()..color = line);
    _paintTooltip(canvas, size, sx, point);
  }

  void _paintTooltip(Canvas canvas, Size size, double x, ChartPoint point) {
    final painter = _layout(
      '${dateLabel(point.date)}  •  ${formatNumber(point.value)}',
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: onLine),
    );
    const boxHeight = 24.0;
    final boxWidth = painter.width + 16;
    final left = math.max(
      2.0,
      math.min(x - boxWidth / 2, size.width - boxWidth - 2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 4, boxWidth, boxHeight),
        const Radius.circular(8),
      ),
      Paint()..color = line,
    );
    painter
      ..paint(canvas, Offset(left + 8, 4 + (boxHeight - painter.height) / 2))
      ..dispose();
  }

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset, {
    bool alignRight = false,
  }) {
    final painter = _layout(text, TextStyle(fontSize: 10, color: label));
    painter
      ..paint(canvas, alignRight ? offset.translate(-painter.width, 0) : offset)
      ..dispose();
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.selected != selected ||
      old.line != line ||
      old.surface != surface ||
      old.grid != grid ||
      !listEquals(old.points, points);
}
