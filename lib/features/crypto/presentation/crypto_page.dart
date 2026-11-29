import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/staggered_entrance.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/charts/sparkline.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/crypto/application/crypto_providers.dart';
import 'package:valyuta_kursi/features/crypto/domain/crypto_coin.dart';
import 'package:valyuta_kursi/features/crypto/presentation/coin_sheet.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';

const _coinColors = <Color>[
  Colors.orange,
  Colors.indigo,
  Colors.teal,
  Colors.pink,
  Colors.blue,
  Colors.green,
  Colors.purple,
  Colors.brown,
];

class CryptoPage extends ConsumerWidget {
  const CryptoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usdRate = ref.watch(
      ratesProvider.select((s) => s.data?.rateOf('USD')),
    );
    final refresh = ref.read(cryptoProvider.notifier).refresh;

    return ResourceView<List<CryptoCoin>>(
      state: ref.watch(cryptoProvider),
      onRetry: refresh,
      builder: (context, snapshot) => ContentWidth(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: StaggeredEntrance(
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: snapshot.data.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) return _SourceNote(snapshot);
                final coin = snapshot.data[i - 1];
                return StaggeredItem(
                  key: ValueKey(coin.id),
                  index: i - 1,
                  child: _CoinTile(
                    coin,
                    usdRate: usdRate,
                    onTap: () => showCoinSheet(
                      context,
                      coin: coin,
                      usdRate: usdRate,
                      updatedAt: snapshot.updatedAt,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SourceNote extends StatelessWidget {
  const _SourceNote(this.snapshot);

  final Snapshot<List<CryptoCoin>> snapshot;

  @override
  Widget build(BuildContext context) {
    final updatedAt = snapshot.updatedAt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Text(
        "Narxlar CoinGecko'dan (USD). So'mdagi qiymat MB kursi bo'yicha "
        'hisoblangan.'
        '${updatedAt == null ? '' : '\nYangilangan: ${formatDateTime(updatedAt)}'}',
        style: context.texts.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _CoinTile extends StatelessWidget {
  const _CoinTile(this.coin, {required this.usdRate, required this.onTap});

  final CryptoCoin coin;
  final double? usdRate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.texts.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final spark = coin.sparkline;
    final weekTrend = spark.length >= 2
        ? spark.last - spark.first
        : coin.change24h;
    final usd = usdRate;
    final symbol = coin.symbol;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 22,
                backgroundColor:
                    _coinColors[symbol.codeUnitAt(0) % _coinColors.length],
                foregroundColor: Colors.white,
                child: Text(
                  symbol.length > 3 ? symbol.substring(0, 3) : symbol,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coin.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall,
                  ),
                  Text(symbol, style: muted),
                ],
              ),
            ),
            Sparkline(
              values: spark,
              color: weekTrend >= 0 ? context.market.rise : context.market.fall,
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 112,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedValue(
                    '\$${formatNumber(coin.price)}',
                    alignment: Alignment.centerRight,
                    style: context.texts.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (usd != null)
                    FittedValue(
                      formatSom(coin.price * usd, digits: 0),
                      alignment: Alignment.centerRight,
                      style: muted,
                    ),
                  const SizedBox(height: 4),
                  PercentBadge(coin.change24h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
