import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/storage/text_cache.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

const cbuBaseUrl = 'https://cbu.uz/uz/arkhiv-kursov-valyut/json/';

class RatesRepository {
  const RatesRepository(this._api, this._cache, this._now);

  final ApiClient _api;
  final TextCache _cache;
  final DateTime Function() _now;

  Snapshot<RateTable>? readCache() {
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

  Future<Snapshot<RateTable>> fetchLatest() async {
    final body = await _api.get(Uri.parse(cbuBaseUrl));
    // Avval tekshiramiz: buzuq javob yaxshi keshni bosib ketmasin.
    final table = _parse(body);
    final now = _now();
    await _cache.write(body, now);
    return Snapshot(table, updatedAt: now);
  }

  Future<void> clearCache() => _cache.clear();

  RateTable _parse(String body) {
    final rows = decodeJsonList(body, Currency.tryParse);
    final seen = <String>{};
    for (final row in rows) {
      if (!seen.add(row.code)) {
        throw const DataFormatException('Takroriy valyuta kodi');
      }
    }
    return RateTable(rows);
  }
}

final ratesRepositoryProvider = Provider<RatesRepository>(
  (ref) => RatesRepository(
    ref.watch(apiClientProvider),
    TextCache(ref.watch(sharedPreferencesProvider), key: 'cache'),
    ref.watch(clockProvider),
  ),
);
