import 'dart:async';

import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';
import 'package:valyuta_kursi/core/widgets/charts/line_chart.dart';
import 'package:valyuta_kursi/features/crypto/domain/crypto_coin.dart';

/// Soatlik narxlarni vaqt bilan bog'laydi; oxirgi nuqta [end] ga to'g'ri
/// keladi.
List<ChartPoint> sparklinePoints(List<double> prices, DateTime end) => [
  for (final (i, price) in prices.indexed)
    ChartPoint(end.subtract(Duration(hours: prices.length - 1 - i)), price),
];

void showCoinSheet(
  BuildContext context, {
  required CryptoCoin coin,
  required double? usdRate,
  required DateTime? updatedAt,
}) {
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _CoinSheet(
        coin: coin,
        usdRate: usdRate,
        points: sparklinePoints(coin.sparkline, updatedAt ?? DateTime.now()),
      ),
    ),
  );
}

class _CoinSheet extends StatelessWidget {
  const _CoinSheet({
    required this.coin,
    required this.usdRate,
    required this.points,
  });

  final CryptoCoin coin;
  final double? usdRate;
  final List<ChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    final usd = usdRate;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${coin.name} (${coin.symbol})',
                  style: context.texts.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PercentBadge(coin.change24h),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '\$${formatNumber(coin.price)}',
            style: context.texts.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (usd != null)
            Text(
              '≈ ${formatSom(coin.price * usd, digits: 0)}',
              style: context.texts.bodyMedium?.copyWith(color: muted),
            ),
          const SizedBox(height: 16),
          if (points.length >= 2) ...[
            SizedBox(
              height: 260,
              child: LineChart(points: points, dateLabel: formatDayMonthTime),
            ),
            const SizedBox(height: 8),
            Text(
              'Oxirgi 7 kun (soatlik)',
              style: context.texts.bodySmall?.copyWith(color: muted),
            ),
          ] else
            const SizedBox(
              height: 120,
              child: Center(child: Text("Grafik uchun ma'lumot yo'q")),
            ),
        ],
      ),
    );
  }
}
