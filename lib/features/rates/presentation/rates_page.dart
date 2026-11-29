import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/staggered_entrance.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/search_field.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/domain/rates_query.dart';
import 'package:valyuta_kursi/features/rates/domain/share_text.dart';
import 'package:valyuta_kursi/features/rates/presentation/detail_page.dart';
import 'package:valyuta_kursi/features/rates/presentation/widgets/currency_tile.dart';

const _featuredCodes = ['USD', 'EUR', 'RUB'];

class RatesPage extends ConsumerWidget {
  const RatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ResourceView<RateTable>(
      state: ref.watch(ratesProvider),
      onRetry: ref.read(ratesProvider.notifier).refresh,
      builder: (context, snapshot) => StaggeredEntrance(
        child: ContentWidth(
          child: Column(
            children: [
              _Toolbar(table: snapshot.data),
              const _FilterChips(),
              Expanded(child: _RatesList(snapshot: snapshot)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.table});

  final RateTable table;

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final text = ratesShareText(table, ref.read(favoritesProvider));
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showMessage(context, 'Kurslar nusxalandi');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(ratesQueryProvider.notifier);
    final sort = ref.watch(ratesQueryProvider.select((q) => q.sort));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: SearchField(
              hint: 'Valyutani qidiring',
              initialValue: ref.read(ratesQueryProvider).search,
              onChanged: notifier.setSearch,
            ),
          ),
          PopupMenuButton<SortMode>(
            tooltip: 'Saralash',
            icon: const Icon(Icons.sort),
            onSelected: notifier.setSort,
            itemBuilder: (_) => [
              for (final mode in SortMode.values)
                CheckedPopupMenuItem(
                  value: mode,
                  checked: sort == mode,
                  child: Text(mode.label),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Kurslarni nusxalash',
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: () => _copy(context, ref),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends ConsumerWidget {
  const _FilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(ratesQueryProvider.select((q) => q.filter));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          for (final filter in RateFilter.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(filter.label),
                selected: selected == filter,
                onSelected: (_) =>
                    ref.read(ratesQueryProvider.notifier).setFilter(filter),
              ),
            ),
        ],
      ),
    );
  }
}

class _RatesList extends ConsumerWidget {
  const _RatesList({required this.snapshot});

  final Snapshot<RateTable> snapshot;

  String _stamp() {
    final updatedAt = snapshot.updatedAt;
    final effective = snapshot.data.effectiveDate;
    return [
      if (updatedAt != null) 'Yangilangan: ${formatDateTime(updatedAt)}',
      if (effective != null) 'MB kursi: ${formatDate(effective)}',
    ].join('  •  ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = snapshot.data;
    final query = ref.watch(ratesQueryProvider);
    final favorites = ref.watch(favoritesProvider);
    final visible = query.apply(table.currencies, favorites);
    final featured = query.isDefaultView
        ? [for (final code in _featuredCodes) ?table[code]]
        : const <Never>[];

    return RefreshIndicator(
      onRefresh: ref.read(ratesProvider.notifier).refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (featured.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              sliver: SliverToBoxAdapter(
                child: Row(
                  spacing: 8,
                  children: [
                    for (final (i, currency) in featured.indexed)
                      Expanded(
                        child: StaggeredItem(
                          index: i,
                          child: FeaturedCurrencyCard(
                            currency: currency,
                            onTap: () => DetailPage.open(
                              context,
                              currency.code,
                              heroSource: 'featured',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Text(
                _stamp(),
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (visible.isEmpty)
            SliverToBoxAdapter(
              child: query.filter == RateFilter.favorites && favorites.isEmpty
                  ? const EmptyView(
                      icon: Icons.star_border,
                      message:
                          "Hali sevimli valyuta yo'q.\n"
                          "Yulduzcha bosib qo'shing.",
                    )
                  : const EmptyView(
                      icon: Icons.search_off,
                      message: 'Hech narsa topilmadi',
                    ),
            ),
          SliverList.builder(
            itemCount: visible.length,
            itemBuilder: (context, i) {
              final currency = visible[i];
              return StaggeredItem(
                key: ValueKey(currency.code),
                index: i + featured.length,
                child: CurrencyTile(
                  currency: currency,
                  isFavorite: favorites.contains(currency.code),
                  onTap: () => DetailPage.open(
                    context,
                    currency.code,
                    heroSource: 'tile',
                  ),
                  onToggleFavorite: () => ref
                      .read(favoritesProvider.notifier)
                      .toggle(currency.code),
                ),
              );
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
        ],
      ),
    );
  }
}
