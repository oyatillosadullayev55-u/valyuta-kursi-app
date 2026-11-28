import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/alerts/presentation/alert_card.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';
import 'package:valyuta_kursi/features/rates/presentation/widgets/history_section.dart';

class DetailPage extends ConsumerWidget {
  const DetailPage({required this.code, super.key});

  final String code;

  static void open(BuildContext context, String code) {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => DetailPage(code: code)),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(ratesProvider.select((s) => s.data?[code]));
    final isFavorite = ref.watch(
      favoritesProvider.select((f) => f.contains(code)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          currency?.name ?? code,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? 'Sevimlilardan olib tashlash'
                : "Sevimlilarga qo'shish",
            onPressed: () => ref.read(favoritesProvider.notifier).toggle(code),
            isSelected: isFavorite,
            icon: const Icon(Icons.star_border),
            selectedIcon: const Icon(Icons.star, color: Colors.amber),
          ),
        ],
      ),
      body: currency == null
          ? const Center(
              child: EmptyView(
                icon: Icons.help_outline,
                message: "Bu valyuta bo'yicha ma'lumot yo'q",
              ),
            )
          : SafeArea(
              top: false,
              child: ContentWidth(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _Header(currency),
                    const SizedBox(height: 12),
                    _DailyChange(currency),
                    const SizedBox(height: 20),
                    HistorySection(code: code),
                    const SizedBox(height: 24),
                    _QuickCalculator(currency),
                    const SizedBox(height: 24),
                    AlertCard(currency: currency),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.currency);

  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final onPrimary = context.colors.onPrimary;
    final date = currency.date;
    return HeroCard(
      child: Row(
        children: [
          FlagCircle(currency.code, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1 ${currency.code} ='),
                FittedValue(
                  formatSom(currency.perUnit),
                  style: context.texts.headlineMedium?.copyWith(
                    color: onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (date != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'MB kursi: ${formatDate(date)}',
                    style: context.texts.bodySmall?.copyWith(color: onPrimary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyChange extends StatelessWidget {
  const _DailyChange(this.currency);

  final Currency currency;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PercentBadge(currency.changePercent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${formatSigned(currency.diffPerUnit)} kechagiga nisbatan',
            style: context.texts.bodySmall?.copyWith(
              color: context.trendColor(currency.diffPerUnit),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickCalculator extends StatefulWidget {
  const _QuickCalculator(this.currency);

  final Currency currency;

  @override
  State<_QuickCalculator> createState() => _QuickCalculatorState();
}

class _QuickCalculatorState extends State<_QuickCalculator> {
  final _amount = TextEditingController(text: '1');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Tezkor hisoblash'),
        const SizedBox(height: 8),
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [AmountInputFormatter()],
          decoration: InputDecoration(
            labelText: 'Miqdor',
            suffixText: widget.currency.code,
          ),
        ),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: _amount,
          builder: (context, _) {
            final amount = parseAmount(_amount.text) ?? 0;
            return Text(
              '= ${formatSom(amount * widget.currency.perUnit, digits: 2)}',
              style: context.texts.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
      ],
    );
  }
}
