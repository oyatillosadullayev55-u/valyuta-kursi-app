import 'package:flutter/foundation.dart';

/// Vaqt qatoridagi bitta nuqta.
@immutable
class ChartPoint {
  const ChartPoint(this.date, this.value);

  final DateTime date;
  final double value;

  @override
  bool operator ==(Object other) =>
      other is ChartPoint && other.date == date && other.value == value;

  @override
  int get hashCode => Object.hash(date, value);

  @override
  String toString() => 'ChartPoint($date, $value)';
}
