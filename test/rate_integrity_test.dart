import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/storage/text_cache.dart';
import 'package:valyuta_kursi/features/rates/data/rates_repository.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

void main() {
  test('rejects calendar overflow but accepts leap days', () {
    expect(Currency.parseCbuDate('29.02.2024'), DateTime(2024, 2, 29));
    expect(Currency.parseCbuDate('29.02.2025'), isNull);
    expect(Currency.parseCbuDate('31.04.2026'), isNull);
  });

  test('nominal, non-finite changes and conversion boundaries', () {
    final row = Currency.tryParse({
      'Ccy': 'JPY', 'Rate': '8500', 'Nominal': '100', 'Diff': 'NaN',
    })!;
    expect(row.diff, 0);
    final table = RateTable([row]);
    expect(table.convert(2, 'JPY', 'UZS'), 170);
    expect(table.convert(170, 'UZS', 'JPY'), closeTo(2, 1e-10));
    expect(table.convert(double.nan, 'JPY', 'JPY'), isNull);
    expect(table.convert(double.maxFinite, 'JPY', 'UZS'), isNull);
    expect(table.convert(double.maxFinite, 'JPY', 'JPY'), double.maxFinite);
  });

  test('duplicate codes never replace the last good snapshot', () async {
    const saved = '[{"Ccy":"USD","Rate":"12000"}]';
    SharedPreferences.setMockInitialValues({
      'rates': saved, 'rates_time': 'bad timestamp',
    });
    final prefs = await SharedPreferences.getInstance();
    final cache = TextCache(prefs, key: 'rates');
    final client = MockClient((_) async => http.Response(
      '[{"Ccy":"USD","Rate":1},{"Ccy":"USD","Rate":2}]', 200,
    ));
    addTearDown(client.close);
    final repo = RatesRepository(ApiClient(client), cache, DateTime.now);
    expect(repo.readCache()!.updatedAt, isNull);
    await expectLater(repo.fetchLatest(), throwsA(isA<DataFormatException>()));
    expect(repo.readCache()!.data.rateOf('USD'), 12000);
    expect(cache.read()!.body, saved);
    await prefs.setInt('rates', 7);
    expect(repo.readCache(), isNull);
  });
}
