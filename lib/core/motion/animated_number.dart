import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';

/// Qiymat o'zgarganda raqamni eskisidan yangisiga "sanab" o'tkazadi.
///
/// Ekran o'quvchiga faqat yakuniy qiymat aytiladi.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    required this.value,
    required this.format,
    super.key,
    this.style,
    this.fromZero = false,
    this.duration = Motion.long,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;

  /// Birinchi ko'rinishda noldan boshlab sanaydi.
  final bool fromZero;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final target = value.isFinite ? value : 0.0;
    return Semantics(
      container: true,
      label: format(value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: fromZero ? 0 : target, end: target),
        duration: Motion.of(context, duration),
        curve: Motion.enter,
        builder: (context, current, _) =>
            Text(format(value.isFinite ? current : value), style: style),
      ),
    );
  }
}
