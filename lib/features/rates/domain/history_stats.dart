import 'dart:math' as math;

import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';

enum Volatility {
  low('past'),
  medium("o'rtacha"),
  high('yuqori');

  const Volatility(this.label);

  final String label;
}

/// Tarix bo'yicha oddiy statistika (maslahat emas).
class HistoryStats {
  const HistoryStats._({
    required this.min,
    required this.max,
    required this.average,
    required this.changePercent,
    required this.versusAveragePercent,
    required this.deviationPercent,
  });

  /// Kamida ikki nuqta bo'lmasa `null`.
  static HistoryStats? from(List<ChartPoint> points) {
    if (points.length < 2) return null;
    var min = points.first;
    var max = points.first;
    var sum = 0.0;
    for (final p in points) {
      if (p.value < min.value) min = p;
      if (p.value > max.value) max = p;
      sum += p.value;
    }
    final average = sum / points.length;
    final variance =
        points.fold<double>(
          0,
          (acc, p) => acc + math.pow(p.value - average, 2),
        ) /
        points.length;
    final first = points.first.value;
    final last = points.last.value;
    double percent(double part, double whole) =>
        whole == 0 ? 0 : part / whole * 100;

    return HistoryStats._(
      min: min,
      max: max,
      average: average,
      changePercent: percent(last - first, first),
      versusAveragePercent: percent(last - average, average),
      deviationPercent: percent(math.sqrt(variance), average),
    );
  }

  final ChartPoint min;
  final ChartPoint max;
  final double average;
  final double changePercent;
  final double versusAveragePercent;

  /// Standart og'ish, o'rtachaga nisbatan foizda.
  final double deviationPercent;

  Volatility get volatility => deviationPercent < 0.4
      ? Volatility.low
      : deviationPercent < 1.2
      ? Volatility.medium
      : Volatility.high;
}
