import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/features/rates/data/history_repository.dart';

import '../helpers.dart';

/// So'ralgan sanani amal sanasi sifatida qaytaradi.
Future<http.Response> _dated(http.Request request, {String? fixedDate}) async {
  final day = DateTime.parse(
    request.url.pathSegments.where((s) => s.isNotEmpty).last,
  );
  final date = fixedDate ?? '${day.day}.${day.month}.${day.year}';
  return jsonResponse(
    jsonEncode([currencyJson('USD', '${12000 + day.day}', date: date)]),
  );
}

void main() {
  group('sampleDates', () {
    test('7 kun — har kuni', () {
      final dates = HistoryRepository.sampleDates(testNow, 7);
      expect(dates, hasLength(7));
      expect(dates.first, DateTime(2026, 11, 22));
      expect(dates.last, DateTime(2026, 11, 28));
    });

    test('90 kun — so\'rovlar soni cheklangan', () {
      final dates = HistoryRepository.sampleDates(testNow, 90);
      expect(dates.length, lessThanOrEqualTo(31));
      expect(dates.last, DateTime(2026, 11, 28));
    });
  });

  test('o\'tgan kunlar keshlanadi, bugun qayta so\'raladi', () async {
    var calls = 0;
    final repo = HistoryRepository(
      testApi((r) {
        calls++;
        return _dated(r);
      }),
      await testPrefs(),
      () => testNow,
    );

    final first = await repo.load('USD', 7);
    expect(first, hasLength(7));
    expect(calls, 7);

    final second = await repo.load('USD', 7);
    expect(second, first);
    expect(calls, 8);

    await repo.clearCache();
    await repo.load('USD', 7);
    expect(calls, 15);
  });

  test('bir xil amal sanasi bitta nuqtaga birlashadi', () async {
    final repo = HistoryRepository(
      testApi((r) => _dated(r, fixedDate: '27.11.2026')),
      await testPrefs(),
      () => testNow,
    );
    expect(await repo.load('USD', 7), hasLength(1));
  });

  test('oflaynda birinchi paketdan keyin to\'xtaydi', () async {
    var calls = 0;
    final repo = HistoryRepository(
      testApi((_) async {
        calls++;
        throw http.ClientException('oflayn');
      }),
      await testPrefs(),
      () => testNow,
    );
    await expectLater(repo.load('USD', 30), throwsA(isA<NetworkException>()));
    // 6 ta sana x 3 urinish.
    expect(calls, 18);
  });

  test('oflaynda saqlangan kunlar ko\'rsatiladi', () async {
    final prefs = await testPrefs();
    await HistoryRepository(
      testApi(_dated),
      prefs,
      () => testNow,
    ).load('USD', 7);

    final offline = HistoryRepository(
      testApi((_) async => throw http.ClientException('oflayn')),
      prefs,
      () => testNow,
    );
    expect(await offline.load('USD', 7), hasLength(6));
  });

  test('buzuq kesh e\'tiborsiz qoldiriladi', () async {
    final repo = HistoryRepository(
      testApi(_dated),
      await testPrefs({'hist_v1_USD': '{buzuq'}),
      () => testNow,
    );
    expect(await repo.load('USD', 7), hasLength(7));
  });
}
