import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/transitions.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';
import 'package:valyuta_kursi/core/widgets/charts/line_chart.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/history_stats.dart';

const _periods = [7, 30, 90];

/// Davr tanlash, grafik, ko'rsatkichlar va tahlil.
class HistorySection extends ConsumerStatefulWidget {
  const HistorySection({required this.code, super.key});

  final String code;

  @override
  ConsumerState<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends ConsumerState<HistorySection> {
  int _days = _periods.first;

  @override
  Widget build(BuildContext context) {
    final provider = historyProvider((code: widget.code, days: _days));
    final history = ref.watch(provider);
    final points = history.isLoading
        ? const <ChartPoint>[]
        : history.value ?? const <ChartPoint>[];
    final stats = HistoryStats.from(points);

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final days in _periods)
                ButtonSegment(value: days, label: Text('$days kun')),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 240,
          child: StateSwitcher(
            stateKey: history.isLoading
                ? 'loading'
                : history.hasError
                ? 'error'
                : 'data-$_days',
            child: history.when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ChartMessage(
                error is AppException
                    ? error.message
                    : "Grafikni yuklab bo'lmadi",
                onRetry: () => ref.invalidate(provider),
              ),
              data: (data) => data.length < 2
                  ? _ChartMessage(
                      "Grafik uchun ma'lumot topilmadi",
                      onRetry: () => ref.invalidate(provider),
                    )
                  : LineChart(points: data),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _StatsRow(stats),
        if (stats != null && points.length >= 4) ...[
          const SizedBox(height: 24),
          _Insights(stats),
        ],
      ],
    );
  }
}

class _ChartMessage extends StatelessWidget {
  const _ChartMessage(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Qayta urinish')),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow(this.stats);

  final HistoryStats? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Row(
      children: [
        _Stat('Eng past', s == null ? '—' : formatNumber(s.min.value)),
        _Stat("O'rtacha", s == null ? '—' : formatNumber(s.average)),
        _Stat('Eng yuqori', s == null ? '—' : formatNumber(s.max.value)),
        _Stat(
          'Davr',
          s == null ? '—' : formatPercent(s.changePercent),
          color: s == null ? null : context.trendColor(s.changePercent),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedValue(
              value,
              alignment: Alignment.center,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarix asosidagi oddiy tahlil (maslahat emas, faqat statistika).
class _Insights extends StatelessWidget {
  const _Insights(this.stats);

  final HistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final change = stats.changePercent;
    final versus = stats.versusAveragePercent;
    final (icon, verb) = change > 0
        ? (Icons.trending_up, 'oshdi')
        : change < 0
        ? (Icons.trending_down, 'tushdi')
        : (Icons.trending_flat, "o'zgarmadi");

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.colors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Tahlil'),
            const SizedBox(height: 4),
            line(
              icon,
              'Davr mobaynida kurs '
              '${formatNumber(change.abs(), digits: 2)}% $verb',
            ),
            line(
              Icons.straighten,
              "Joriy kurs davr o'rtachasidan "
              '${formatNumber(versus.abs(), digits: 2)}% '
              '${versus >= 0 ? 'yuqori' : 'past'}',
            ),
            line(
              Icons.show_chart,
              "O'zgaruvchanlik: ${stats.volatility.label} "
              '(${formatNumber(stats.deviationPercent, digits: 2)}%)',
            ),
            line(
              Icons.event,
              'Eng yuqori kurs: ${formatDate(stats.max.date)}\n'
              'Eng past kurs: ${formatDate(stats.min.date)}',
            ),
          ],
        ),
      ),
    );
  }
}
