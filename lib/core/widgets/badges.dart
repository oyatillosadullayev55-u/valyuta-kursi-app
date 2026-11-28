import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/flags.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';

/// Foiz nishonchasi (+0.25%).
class PercentBadge extends StatelessWidget {
  const PercentBadge(this.percent, {super.key});

  final double percent;

  @override
  Widget build(BuildContext context) {
    final color = context.trendColor(percent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        formatPercent(percent),
        style: context.texts.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class FlagCircle extends StatelessWidget {
  const FlagCircle(this.code, {super.key, this.size = 44});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Text(
          flagOf(code),
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: size * 0.5),
        ),
      ),
    );
  }
}
