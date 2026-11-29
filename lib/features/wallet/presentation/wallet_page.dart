import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/animated_number.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';
import 'package:valyuta_kursi/core/motion/staggered_entrance.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/charts/donut_chart.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/wallet/application/wallet_providers.dart';
import 'package:valyuta_kursi/features/wallet/domain/portfolio.dart';
import 'package:valyuta_kursi/features/wallet/presentation/holding_dialog.dart';

const _sliceColors = <Color>[
  Colors.deepPurple,
  Colors.teal,
  Colors.orange,
  Colors.pink,
  Colors.blue,
  Colors.green,
];

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ResourceView<RateTable>(
      state: ref.watch(ratesProvider),
      onRetry: ref.read(ratesProvider.notifier).refresh,
      builder: (context, snapshot) {
        final table = snapshot.data;
        final portfolio = Portfolio.evaluate(ref.watch(walletProvider), table);
        final slices = portfolio.slices();

        var order = 0;
        Widget enter(Widget child, {Key? key}) =>
            StaggeredItem(key: key, index: order++, child: child);

        return ContentWidth(
          child: StaggeredEntrance(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                enter(
                  _BalanceCard(
                    portfolio: portfolio,
                    usdRate: table.rateOf('USD'),
                  ),
                ),
                const SizedBox(height: 16),
                enter(
                  FilledButton.icon(
                    onPressed: () => _add(context, ref, table),
                    icon: const Icon(Icons.add),
                    label: const Text("Valyuta qo'shish"),
                  ),
                ),
                const SizedBox(height: 16),
                if (portfolio.holdings.isEmpty)
                  enter(
                    const EmptyView(
                      icon: Icons.account_balance_wallet_outlined,
                      message:
                          "Hamyon bo'sh.\nQo'lingizdagi valyutalarni qo'shing — "
                          "umumiy qiymat va kunlik o'zgarish avtomatik "
                          'hisoblanadi.',
                    ),
                  ),
                if (slices.isNotEmpty) ...[
                  enter(_Distribution(slices)),
                  const SizedBox(height: 8),
                ],
                for (final holding in portfolio.holdings)
                  enter(
                    key: ValueKey(holding.code),
                    _HoldingTile(
                      holding,
                      onTap: () => _edit(context, ref, table, holding),
                      onDelete: () => _remove(context, ref, holding),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    RateTable table,
  ) async {
    final wallet = ref.read(walletProvider.notifier);
    final result = await showHoldingDialog(context, table: table);
    if (result != null) wallet.add(result.code, result.amount);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    RateTable table,
    Holding holding,
  ) async {
    final wallet = ref.read(walletProvider.notifier);
    final result = await showHoldingDialog(
      context,
      table: table,
      editing: (code: holding.code, amount: holding.amount),
    );
    if (result != null) wallet.set(result.code, result.amount);
  }

  void _remove(BuildContext context, WidgetRef ref, Holding holding) {
    final wallet = ref.read(walletProvider.notifier)..remove(holding.code);
    showMessage(
      context,
      "${holding.code} o'chirildi",
      action: SnackBarAction(
        label: 'Qaytarish',
        onPressed: () => wallet.set(holding.code, holding.amount),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.portfolio, required this.usdRate});

  final Portfolio portfolio;
  final double? usdRate;

  @override
  Widget build(BuildContext context) {
    final change = portfolio.dayChange;
    final onPrimary = context.colors.onPrimary;
    final usd = usdRate;

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Umumiy balans'),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedNumber(
              value: portfolio.total,
              format: (v) => formatSom(v, digits: 0),
              fromZero: true,
              duration: Motion.extraLong,
              style: context.texts.headlineMedium?.copyWith(
                color: onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (usd != null && usd > 0)
            Text('≈ ${formatNumber(portfolio.total / usd, digits: 2)} USD'),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                change > 0
                    ? Icons.trending_up
                    : change < 0
                    ? Icons.trending_down
                    : Icons.trending_flat,
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${formatSigned(change, digits: 0)} '
                  "so'm (${formatPercent(portfolio.dayChangePercent)}) "
                  'kechagiga nisbatan',
                  style: context.texts.bodySmall?.copyWith(color: onPrimary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Distribution extends StatelessWidget {
  const _Distribution(this.slices);

  /// Bundan tor kartada diagramma va izoh ustma-ust joylashadi.
  static const _sideBySideWidth = 300.0;

  final List<PortfolioSlice> slices;

  @override
  Widget build(BuildContext context) {
    final chart = DonutChart(
      values: [for (final s in slices) s.share],
      colors: _sliceColors,
      center: Icon(
        Icons.account_balance_wallet_outlined,
        color: context.colors.outline,
      ),
    );
    final legend = Column(
      children: [
        for (final (i, slice) in slices.indexed)
          _LegendRow(slice, color: _sliceColors[i % _sliceColors.length]),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth < _sideBySideWidth
              ? Column(children: [chart, const SizedBox(height: 12), legend])
              : Row(
                  children: [
                    chart,
                    const SizedBox(width: 16),
                    Expanded(child: legend),
                  ],
                ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow(this.slice, {required this.color});

  final PortfolioSlice slice;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(slice.label, overflow: TextOverflow.ellipsis)),
          Text(
            '${formatNumber(slice.share * 100, digits: 1)}%',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _HoldingTile extends StatelessWidget {
  const _HoldingTile(
    this.holding, {
    required this.onTap,
    required this.onDelete,
  });

  final Holding holding;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final value = holding.value;
    final bold = context.texts.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            FlagCircle(holding.code),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(holding.code, style: bold),
                  Text(
                    '${formatPlain(holding.amount)} ${holding.code}',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedValue(
                value == null ? "Kurs yo'q" : formatSom(value, digits: 0),
                alignment: Alignment.centerRight,
                style: bold,
              ),
            ),
            IconButton(
              tooltip: "O'chirish",
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, color: context.colors.outline),
            ),
          ],
        ),
      ),
    );
  }
}
