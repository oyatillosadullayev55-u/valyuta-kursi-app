import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/animated_number.dart';
import 'package:valyuta_kursi/core/motion/staggered_entrance.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/alerts/presentation/alert_card.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';
import 'package:valyuta_kursi/features/rates/presentation/widgets/currency_tile.dart';
import 'package:valyuta_kursi/features/rates/presentation/widgets/history_section.dart';

class DetailPage extends ConsumerWidget {
  const DetailPage({required this.code, super.key, this.heroSource});

  final String code;

  /// Bayroq qaysi ro'yxatdan "uchib" kelishi ([flagHeroTag]).
  final String? heroSource;

  static void open(BuildContext context, String code, {String? heroSource}) {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DetailPage(code: code, heroSource: heroSource),
        ),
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
          FavoriteButton(
            isFavorite: isFavorite,
            onPressed: () => ref.read(favoritesProvider.notifier).toggle(code),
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
                child: StaggeredEntrance(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final (i, section) in [
                        _Header(currency, heroSource: heroSource),
                        _DailyChange(currency),
                        HistorySection(code: code),
                        _QuickCalculator(currency),
                        AlertCard(currency: currency),
                      ].indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
                          child: StaggeredItem(index: i, child: section),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.currency, {this.heroSource});

  final Currency currency;
  final String? heroSource;

  @override
  Widget build(BuildContext context) {
    final onPrimary = context.colors.onPrimary;
    final date = currency.date;
    return HeroCard(
      child: Row(
        children: [
          if (heroSource case final source?)
            Hero(
              tag: flagHeroTag(source, currency.code),
              child: FlagCircle(currency.code, size: 56),
            )
          else
            FlagCircle(currency.code, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1 ${currency.code} ='),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedNumber(
                    value: currency.perUnit,
                    format: formatSom,
                    style: context.texts.headlineMedium?.copyWith(
                      color: onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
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
