import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';

class CurrencyTile extends StatelessWidget {
  const CurrencyTile({
    required this.currency,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    super.key,
  });

  final Currency currency;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            FlagCircle(currency.code),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currency.nominal > 1
                        ? '${currency.code} • 1 birlik narxi'
                        : currency.code,
                    style: context.texts.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatNumber(currency.perUnit),
                  style: context.texts.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                PercentBadge(currency.changePercent),
              ],
            ),
            IconButton(
              tooltip: isFavorite
                  ? 'Sevimlilardan olib tashlash'
                  : "Sevimlilarga qo'shish",
              onPressed: onToggleFavorite,
              isSelected: isFavorite,
              icon: Icon(Icons.star_border, color: muted),
              selectedIcon: const Icon(Icons.star, color: Colors.amber),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ro'yxat tepasidagi asosiy valyuta kartasi.
class FeaturedCurrencyCard extends StatelessWidget {
  const FeaturedCurrencyCard({
    required this.currency,
    required this.onTap,
    super.key,
  });

  final Currency currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FlagCircle(currency.code, size: 26),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      currency.code,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatNumber(currency.perUnit),
                  style: context.texts.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              PercentBadge(currency.changePercent),
            ],
          ),
        ),
      ),
    );
  }
}
