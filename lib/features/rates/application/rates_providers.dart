import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';
import 'package:valyuta_kursi/features/rates/data/history_repository.dart';
import 'package:valyuta_kursi/features/rates/data/rates_repository.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/domain/rates_query.dart';

class RatesNotifier extends ResourceNotifier<RateTable> {
  @override
  Snapshot<RateTable>? readCache() =>
      ref.read(ratesRepositoryProvider).readCache();

  @override
  Future<Snapshot<RateTable>> fetch() =>
      ref.read(ratesRepositoryProvider).fetchLatest();
}

final ratesProvider = NotifierProvider<RatesNotifier, ResourceState<RateTable>>(
  RatesNotifier.new,
);

class FavoritesNotifier extends Notifier<Set<String>> {
  static const _key = 'fav';

  @override
  Set<String> build() => Set.unmodifiable(
    ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [],
  );

  void toggle(String code) {
    final next = {...state};
    if (!next.remove(code)) next.add(code);
    state = Set.unmodifiable(next);
    unawaited(
      ref.read(sharedPreferencesProvider).setStringList(_key, next.toList()),
    );
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

class RatesQueryNotifier extends Notifier<RatesQuery> {
  static const _sortKey = 'sort';

  @override
  RatesQuery build() {
    final index = ref.watch(sharedPreferencesProvider).getInt(_sortKey) ?? 0;
    return RatesQuery(
      sort: SortMode.values.elementAtOrNull(index) ?? SortMode.byName,
    );
  }

  void setSearch(String search) => state = state.copyWith(search: search);

  void setFilter(RateFilter filter) => state = state.copyWith(filter: filter);

  void setSort(SortMode sort) {
    state = state.copyWith(sort: sort);
    unawaited(ref.read(sharedPreferencesProvider).setInt(_sortKey, sort.index));
  }
}

final ratesQueryProvider = NotifierProvider<RatesQueryNotifier, RatesQuery>(
  RatesQueryNotifier.new,
);

typedef HistoryRequest = ({String code, int days});

final historyProvider = FutureProvider.autoDispose
    .family<List<ChartPoint>, HistoryRequest>(
      (ref, request) =>
          ref.watch(historyRepositoryProvider).load(request.code, request.days),
    );
