import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/storage/text_cache.dart';
import 'package:valyuta_kursi/features/crypto/domain/crypto_coin.dart';

const _coinIds = [
  'bitcoin',
  'ethereum',
  'tether',
  'binancecoin',
  'solana',
  'ripple',
  'the-open-network',
  'dogecoin',
  'tron',
  'cardano',
];

final cryptoUrl = Uri.https('api.coingecko.com', '/api/v3/coins/markets', {
  'vs_currency': 'usd',
  'ids': _coinIds.join(','),
  'order': 'market_cap_desc',
  'sparkline': 'true',
  'price_change_percentage': '24h',
});

class CryptoRepository {
  const CryptoRepository(this._api, this._cache, this._now);

  final ApiClient _api;
  final TextCache _cache;
  final DateTime Function() _now;

  Snapshot<List<CryptoCoin>>? readCache() {
    final cached = _cache.read();
    if (cached == null) return null;
    try {
      return Snapshot(
        _parse(cached.body),
        updatedAt: cached.savedAt,
        fromCache: true,
      );
    } on AppException {
      return null;
    }
  }

  Future<Snapshot<List<CryptoCoin>>> fetchLatest() async {
    final body = await _api.get(cryptoUrl);
    final coins = _parse(body);
    final now = _now();
    await _cache.write(body, now);
    return Snapshot(coins, updatedAt: now);
  }

  Future<void> clearCache() => _cache.clear();

  List<CryptoCoin> _parse(String body) =>
      decodeJsonList(body, CryptoCoin.tryParse);
}

final cryptoRepositoryProvider = Provider<CryptoRepository>(
  (ref) => CryptoRepository(
    ref.watch(apiClientProvider),
    TextCache(ref.watch(sharedPreferencesProvider), key: 'crypto_cache'),
    ref.watch(clockProvider),
  ),
);
