import 'package:flutter/foundation.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';

/// Tartibi saqlangan sozlama indeksiga bog'liq.
enum SortMode {
  byName("Nomi bo'yicha"),
  byRate("Kursi bo'yicha"),
  byChange("O'zgarishi bo'yicha");

  const SortMode(this.label);

  final String label;
}

enum RateFilter {
  all('Hammasi'),
  favorites('Sevimli'),
  rising("O'sayotgan"),
  falling('Tushayotgan');

  const RateFilter(this.label);

  final String label;
}

final _apostrophes = RegExp("['`‘’ʻʼ]");

/// Qidiruvda registr va tutuq belgisi turlari farq qilmasin.
String searchKey(String text) =>
    text.trim().toLowerCase().replaceAll(_apostrophes, '');

bool matchesSearch(String query, String code, String name) {
  final key = searchKey(query);
  return key.isEmpty ||
      searchKey(code).contains(key) ||
      searchKey(name).contains(key);
}

@immutable
class RatesQuery {
  const RatesQuery({
    this.search = '',
    this.filter = RateFilter.all,
    this.sort = SortMode.byName,
  });

  final String search;
  final RateFilter filter;
  final SortMode sort;

  bool get isDefaultView => search.trim().isEmpty && filter == RateFilter.all;

  RatesQuery copyWith({String? search, RateFilter? filter, SortMode? sort}) =>
      RatesQuery(
        search: search ?? this.search,
        filter: filter ?? this.filter,
        sort: sort ?? this.sort,
      );

  /// Filtrlaydi va saralaydi; sevimlilar doim tepada.
  List<Currency> apply(Iterable<Currency> source, Set<String> favorites) {
    final result = source.where((c) {
      if (!matchesSearch(search, c.code, c.name)) return false;
      return switch (filter) {
        RateFilter.all => true,
        RateFilter.favorites => favorites.contains(c.code),
        RateFilter.rising => c.diff > 0,
        RateFilter.falling => c.diff < 0,
      };
    }).toList();

    int rank(Currency c) => favorites.contains(c.code) ? 0 : 1;

    return result..sort((a, b) {
      final byFavorite = rank(a) - rank(b);
      if (byFavorite != 0) return byFavorite;
      return switch (sort) {
        SortMode.byName => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        SortMode.byRate => b.perUnit.compareTo(a.perUnit),
        SortMode.byChange => b.changePercent.abs().compareTo(
          a.changePercent.abs(),
        ),
      };
    });
  }
}
