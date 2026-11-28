import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/features/alerts/application/alerts_providers.dart';
import 'package:valyuta_kursi/features/alerts/domain/price_alert.dart';
import 'package:valyuta_kursi/features/converter/application/converter_providers.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/rates_query.dart';
import 'package:valyuta_kursi/features/settings/application/settings_providers.dart';
import 'package:valyuta_kursi/features/wallet/application/wallet_providers.dart';

import '../helpers.dart';

Future<http.Response> offline(http.Request _) async =>
    throw http.ClientException('oflayn');

void main() {
  group('ratesProvider', () {
    test('tarmoqdan yuklaydi va keshga yozadi', () async {
      final prefs = await testPrefs();
      final container = testContainer(prefs);
      expect(container.read(ratesProvider).isLoading, isTrue);

      await container.read(ratesProvider.notifier).refresh();

      final state = container.read(ratesProvider);
      expect(state.data!.rateOf('USD'), 12000);
      expect(state.snapshot!.fromCache, isFalse);
      expect(state.snapshot!.updatedAt, testNow);
      expect(prefs.getString('cache'), ratesBody);
    });

    test('oflaynda kesh ko\'rsatiladi va xato bildiriladi', () async {
      final container = testContainer(
        await testPrefs({'cache': ratesBody}),
        handler: offline,
      );
      expect(container.read(ratesProvider).data, isNotNull);

      await container.read(ratesProvider.notifier).refresh();

      final state = container.read(ratesProvider);
      expect(state.isStale, isTrue);
      expect(state.error, isA<NetworkException>());
      expect(state.snapshot!.fromCache, isTrue);
    });

    test('keshsiz oflaynda faqat xato', () async {
      final container = testContainer(await testPrefs(), handler: offline);
      await container.read(ratesProvider.notifier).refresh();
      final state = container.read(ratesProvider);
      expect(state.snapshot, isNull);
      expect(state.isLoading, isFalse);
      expect(state.error, isNotNull);
    });

    test('buzuq javob yaxshi keshni bosib ketmaydi', () async {
      final prefs = await testPrefs({'cache': ratesBody});
      final container = testContainer(
        prefs,
        handler: (_) async => jsonResponse('<html>'),
      );
      await container.read(ratesProvider.notifier).refresh();
      expect(prefs.getString('cache'), ratesBody);
      expect(container.read(ratesProvider).error, isA<DataFormatException>());
    });

    test('buzuq kesh ilovani yiqitmaydi', () async {
      final container = testContainer(await testPrefs({'cache': 'xato'}));
      expect(container.read(ratesProvider).snapshot, isNull);
      await container.read(ratesProvider.notifier).refresh();
      expect(container.read(ratesProvider).data, isNotNull);
    });

    test('parallel yangilash bitta so\'rov yuboradi', () async {
      var calls = 0;
      final container = testContainer(
        await testPrefs(),
        handler: (r) {
          calls++;
          return fakeServer(r);
        },
      );
      final notifier = container.read(ratesProvider.notifier);
      await Future.wait([notifier.refresh(), notifier.refresh()]);
      expect(calls, 1);

      // Yangi ma'lumot qayta so'ralmaydi.
      await notifier.refreshIfOlderThan(const Duration(minutes: 30));
      expect(calls, 1);
    });
  });

  group('alertMonitor', () {
    const stored = ['USD|11000.0|1', 'EUR|20000.0|1'];

    test('bajarilgan signal ko\'rsatiladi va o\'chiriladi', () async {
      final prefs = await testPrefs({'alerts': stored});
      final container = testContainer(prefs);
      container.listen(alertMonitorProvider, (_, _) {});

      await container.read(ratesProvider.notifier).refresh();
      await container.pump();

      final hits = container.read(alertMonitorProvider);
      expect(hits.single.alert.code, 'USD');
      expect(container.read(alertsProvider).keys, ['EUR']);
      expect(prefs.getStringList('alerts'), ['EUR|20000.0|1']);
    });

    test('eski kesh bo\'yicha signal bermaydi', () async {
      final container = testContainer(
        await testPrefs({'alerts': stored, 'cache': ratesBody}),
        handler: offline,
      );
      container.listen(alertMonitorProvider, (_, _) {});
      await container.read(ratesProvider.notifier).refresh();
      await container.pump();

      expect(container.read(alertMonitorProvider), isEmpty);
      expect(container.read(alertsProvider), hasLength(2));
    });
  });

  group('saqlanadigan holat', () {
    test('hamyon: o\'qish, qo\'shish, o\'chirish', () async {
      final prefs = await testPrefs({
        'wallet': ['USD|10.0', 'buzuq', 'EUR|-1'],
      });
      final container = testContainer(prefs);
      expect(container.read(walletProvider), {'USD': 10.0});

      final wallet = container.read(walletProvider.notifier)
        ..add('USD', 5)
        ..add('RUB', 100);
      expect(prefs.getStringList('wallet'), ['USD|15.0', 'RUB|100.0']);

      wallet.remove('USD');
      expect(container.read(walletProvider), {'RUB': 100.0});
    });

    test('sevimlilar va saralash saqlanadi', () async {
      final prefs = await testPrefs();
      final container = testContainer(prefs);
      final favorites = container.read(favoritesProvider.notifier)
        ..toggle('USD');
      expect(prefs.getStringList('fav'), ['USD']);
      favorites.toggle('USD');
      expect(container.read(favoritesProvider), isEmpty);

      container.read(ratesQueryProvider.notifier).setSort(SortMode.byRate);
      expect(prefs.getInt('sort'), 1);
    });

    test('konvertor bir xil juftlikka yo\'l qo\'ymaydi', () async {
      final container = testContainer(await testPrefs());
      final pair = container.read(converterPairProvider.notifier)
        ..setFrom('UZS');
      expect(container.read(converterPairProvider), (from: 'UZS', to: 'USD'));
      pair.setTo('UZS');
      expect(container.read(converterPairProvider), (from: 'USD', to: 'UZS'));
      pair.swap();
      expect(container.read(converterPairProvider), (from: 'UZS', to: 'USD'));
    });

    test('chegaradan tashqari sozlamalar standartga qaytadi', () async {
      final container = testContainer(
        await testPrefs({'theme': 9, 'accent': -3, 'sort': 42}),
      );
      expect(container.read(settingsProvider), const AppSettings());
      expect(container.read(ratesQueryProvider).sort, SortMode.byName);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
    });

    test('signal saqlash', () async {
      final prefs = await testPrefs();
      testContainer(prefs)
          .read(alertsProvider.notifier)
          .save(const PriceAlert(code: 'USD', target: 1, above: false));
      expect(prefs.getStringList('alerts'), ['USD|1.0|0']);
    });
  });
}
