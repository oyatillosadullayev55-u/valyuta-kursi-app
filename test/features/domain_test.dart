import 'package:flutter_test/flutter_test.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';
import 'package:valyuta_kursi/features/alerts/domain/price_alert.dart';
import 'package:valyuta_kursi/features/crypto/domain/crypto_coin.dart';
import 'package:valyuta_kursi/features/crypto/presentation/coin_sheet.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';
import 'package:valyuta_kursi/features/rates/domain/history_stats.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/domain/rates_query.dart';
import 'package:valyuta_kursi/features/rates/domain/share_text.dart';
import 'package:valyuta_kursi/features/wallet/domain/portfolio.dart';

import '../helpers.dart';

final table = RateTable(decodeJsonList(ratesBody, Currency.tryParse));

void main() {
  group('Currency', () {
    test('nominal hisobga olinadi', () {
      final c = Currency.tryParse(
        currencyJson('JPY', '800', diff: '8', nominal: '10'),
      )!;
      expect(c.perUnit, 80);
      expect(c.diffPerUnit, 0.8);
      expect(c.changePercent, closeTo(0.8 / 79.2 * 100, 1e-9));
      expect(c.date, DateTime(2026, 11, 28));
    });

    test('yaroqsiz yozuv null', () {
      expect(Currency.tryParse(currencyJson('', '1')), isNull);
      expect(Currency.tryParse(currencyJson('USD', 'x')), isNull);
      expect(Currency.tryParse(currencyJson('USD', '0')), isNull);
    });

    test('nol nominal 1 deb olinadi', () {
      final c = Currency.tryParse(currencyJson('A', '5', nominal: '0'))!;
      expect(c.perUnit, 5);
    });
  });

  group('RateTable', () {
    test('so\'m va kross-kurs', () {
      expect(table.rateOf('UZS'), 1);
      expect(table.convert(2, 'USD', 'UZS'), 24000);
      expect(table.convert(13, 'USD', 'EUR'), 12);
    });

    test('noma\'lum valyuta', () {
      expect(table.convert(1, 'XXX', 'UZS'), isNull);
      expect(table.supports('XXX'), isFalse);
    });
  });

  group('RatesQuery', () {
    List<String> codes(RatesQuery q, [Set<String> fav = const {}]) => [
      for (final c in q.apply(table.currencies, fav)) c.code,
    ];

    test('saralash', () {
      expect(codes(const RatesQuery()), ['USD', 'RUB', 'EUR']);
      expect(codes(const RatesQuery(sort: SortMode.byRate)), [
        'EUR',
        'USD',
        'RUB',
      ]);
      expect(codes(const RatesQuery(sort: SortMode.byChange)).first, 'EUR');
    });

    test('sevimlilar tepada', () {
      expect(codes(const RatesQuery(), {'EUR'}).first, 'EUR');
    });

    test('filtr va qidiruv', () {
      expect(codes(const RatesQuery(filter: RateFilter.rising)), ['USD']);
      expect(codes(const RatesQuery(filter: RateFilter.falling)), ['EUR']);
      expect(codes(const RatesQuery(filter: RateFilter.favorites)), isEmpty);
      expect(codes(const RatesQuery(search: ' dollar ')), ['USD']);
    });

    test('tutuq belgisi turi ahamiyatsiz', () {
      expect(matchesSearch("so'm", 'UZS', 'O‘zbek so‘mi'), isTrue);
      expect(matchesSearch('ozbek', 'UZS', "O'zbek so'mi"), isTrue);
    });
  });

  test('ulashish matni', () {
    final text = ratesShareText(table, {'EUR'});
    expect(text, contains('28.11.2026'));
    expect(text, contains("1 EUR = 13 000.00 so'm"));
    expect(text, isNot(contains('USD')));
  });

  group('HistoryStats', () {
    ChartPoint point(int day, double v) =>
        ChartPoint(DateTime(2026, 1, day), v);

    test('hisob-kitob', () {
      final s = HistoryStats.from([
        point(1, 100),
        point(2, 90),
        point(3, 110),
      ])!;
      expect(s.min.value, 90);
      expect(s.max.date.day, 3);
      expect(s.average, 100);
      expect(s.changePercent, 10);
      expect(s.versusAveragePercent, 10);
      expect(s.volatility, Volatility.high);
    });

    test('bitta nuqta yetarli emas', () {
      expect(HistoryStats.from([point(1, 1)]), isNull);
    });
  });

  group('PriceAlert', () {
    const alert = PriceAlert(code: 'USD', target: 12500, above: true);

    test('kodlash oldingi formatga mos', () {
      expect(alert.encode(), 'USD|12500.0|1');
      expect(PriceAlert.tryDecode(alert.encode()), alert);
    });

    test('buzuq yozuvlar', () {
      for (final bad in ['', 'USD|x|1', 'USD|-1|1', '|1|1', 'USD|1']) {
        expect(PriceAlert.tryDecode(bad), isNull, reason: bad);
      }
    });

    test('chegara qiymatida ishlaydi', () {
      expect(alert.isReached(12500), isTrue);
      expect(alert.isReached(12499), isFalse);
      const below = PriceAlert(code: 'USD', target: 100, above: false);
      expect(below.isReached(99), isTrue);
      expect(below.isReached(101), isFalse);
    });
  });

  group('Portfolio', () {
    test('jami, kunlik o\'zgarish va tartib', () {
      final p = Portfolio.evaluate({'UZS': 1000, 'USD': 10, 'EUR': 1}, table);
      expect(p.total, 134000);
      expect(p.dayChange, 80);
      expect(p.holdings.map((h) => h.code), ['USD', 'EUR', 'UZS']);
    });

    test('kursi yo\'q valyuta jamiga qo\'shilmaydi', () {
      final p = Portfolio.evaluate({'XXX': 5}, table);
      expect(p.total, 0);
      expect(p.holdings.single.value, isNull);
      expect(p.slices(), isEmpty);
      expect(p.dayChangePercent, 0);
    });

    test('ortiqcha ulushlar "Boshqa" ga yig\'iladi', () {
      final slices = Portfolio.evaluate({
        'USD': 1,
        'EUR': 1,
        'RUB': 1,
      }, table).slices(limit: 1);
      expect(slices.map((s) => s.label), ['EUR', Portfolio.otherLabel]);
      expect(slices.fold<double>(0, (a, s) => a + s.share), closeTo(1, 1e-9));
    });
  });

  group('CryptoCoin', () {
    test('o\'qiydi', () {
      final coin = decodeJsonList(cryptoBody, CryptoCoin.tryParse).single;
      expect(coin.symbol, 'BTC');
      expect(coin.sparkline, hasLength(3));
    });

    test('narxsiz yozuv tashlanadi', () {
      expect(CryptoCoin.tryParse({'id': 'a', 'symbol': 'a'}), isNull);
    });

    test('sparkline nuqtalari soatlik', () {
      final points = sparklinePoints([1, 2, 3], testNow);
      expect(points.last.date, testNow);
      expect(points.first.date, testNow.subtract(const Duration(hours: 2)));
    });
  });
}
