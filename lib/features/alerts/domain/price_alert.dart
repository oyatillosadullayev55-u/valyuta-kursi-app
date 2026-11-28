import 'package:flutter/foundation.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';

/// Kurs maqsadga yetganda xabar beradigan signal.
@immutable
class PriceAlert {
  const PriceAlert({
    required this.code,
    required this.target,
    required this.above,
  });

  final String code;

  /// So'mdagi maqsad kurs.
  final double target;

  /// `true` — kurs oshganda, `false` — tushganda.
  final bool above;

  bool isReached(double rate) => above ? rate >= target : rate <= target;

  String get condition => '${above ? '≥' : '≤'} ${formatSom(target)}';

  String encode() => '$code|$target|${above ? 1 : 0}';

  static PriceAlert? tryDecode(String text) {
    final parts = text.split('|');
    if (parts.length != 3 || parts[0].isEmpty) return null;
    final target = double.tryParse(parts[1]);
    if (target == null || !target.isFinite || target <= 0) return null;
    return PriceAlert(code: parts[0], target: target, above: parts[2] == '1');
  }

  @override
  bool operator ==(Object other) =>
      other is PriceAlert &&
      other.code == code &&
      other.target == target &&
      other.above == above;

  @override
  int get hashCode => Object.hash(code, target, above);
}

/// Ishga tushgan signal.
@immutable
class AlertHit {
  const AlertHit(this.alert, this.rate);

  final PriceAlert alert;
  final double rate;

  String get message =>
      '${alert.code} kursi maqsadga yetdi: ${formatSom(rate)}';
}
