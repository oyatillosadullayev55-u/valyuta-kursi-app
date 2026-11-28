import 'package:flutter/foundation.dart';

@immutable
class CryptoCoin {
  const CryptoCoin({
    required this.id,
    required this.symbol,
    required this.name,
    required this.price,
    required this.change24h,
    this.sparkline = const [],
  });

  final String id;
  final String symbol;
  final String name;

  /// USD.
  final double price;

  /// Foizda.
  final double change24h;

  /// Oxirgi 7 kunning soatlik narxlari.
  final List<double> sparkline;

  /// CoinGecko `/coins/markets` formati. Narxi yo'q yozuv uchun `null`.
  static CryptoCoin? tryParse(Map<String, dynamic> json) {
    final id = json['id'];
    final symbol = json['symbol'];
    final price = json['current_price'];
    if (id is! String || symbol is! String || symbol.isEmpty || price is! num) {
      return null;
    }
    final change = json['price_change_percentage_24h'];
    final spark = switch (json['sparkline_in_7d']) {
      {'price': final List<Object?> prices} => [
        for (final p in prices.whereType<num>()) p.toDouble(),
      ],
      _ => const <double>[],
    };
    final name = json['name'];
    return CryptoCoin(
      id: id,
      symbol: symbol.toUpperCase(),
      name: name is String ? name : symbol.toUpperCase(),
      price: price.toDouble(),
      change24h: change is num ? change.toDouble() : 0,
      sparkline: spark,
    );
  }
}
