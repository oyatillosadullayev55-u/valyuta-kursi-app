import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';

final testNow = DateTime(2026, 11, 28, 12);

Map<String, Object> currencyJson(
  String code,
  String rate, {
  String diff = '0',
  String nominal = '1',
  String? name,
  String date = '28.11.2026',
}) => {
  'Ccy': code,
  'CcyNm_UZ': name ?? '$code nomi',
  'Rate': rate,
  'Diff': diff,
  'Nominal': nominal,
  'Date': date,
};

final ratesBody = jsonEncode([
  currencyJson('USD', '12000', diff: '10', name: 'AQSH dollari'),
  currencyJson('EUR', '13000', diff: '-20', name: 'Yevro'),
  currencyJson('RUB', '150', name: 'Rossiya rubli'),
]);

final cryptoBody = jsonEncode([
  {
    'id': 'bitcoin',
    'symbol': 'btc',
    'name': 'Bitcoin',
    'current_price': 60000,
    'price_change_percentage_24h': -1.5,
    'sparkline_in_7d': {
      'price': [59000, 61000, 60000],
    },
  },
]);

http.Response jsonResponse(String body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(body), status);

/// Tarmoqni [handler] bilan almashtiradigan, kutishsiz API mijozi.
ApiClient testApi(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(MockClient(handler), retryDelay: Duration.zero);

/// Odatiy javoblar: CBU va CoinGecko.
Future<http.Response> fakeServer(http.Request request) async {
  if (request.url.host == 'api.coingecko.com') return jsonResponse(cryptoBody);
  return jsonResponse(ratesBody);
}

Future<SharedPreferences> testPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

ProviderContainer testContainer(
  SharedPreferences prefs, {
  Future<http.Response> Function(http.Request) handler = fakeServer,
}) => ProviderContainer.test(
  retry: (_, _) => null,
  overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    apiClientProvider.overrideWithValue(testApi(handler)),
    clockProvider.overrideWithValue(() => testNow),
  ],
);
