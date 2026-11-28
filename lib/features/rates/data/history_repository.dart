import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/widgets/charts/chart_point.dart';
import 'package:valyuta_kursi/features/rates/data/rates_repository.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';

/// Kurs tarixi. CBU da davr bo'yicha so'rov yo'q, har sana alohida olinadi,
/// shu sababli o'tgan kunlar qurilmada saqlanadi.
class HistoryRepository {
  const HistoryRepository(this._api, this._prefs, this._now);

  static const _prefix = 'hist_v1_';
  static const _maxSamples = 30;
  static const _batchSize = 6;
  static const _keepDays = 100;

  final ApiClient _api;
  final SharedPreferences _prefs;
  final DateTime Function() _now;

  /// So'raladigan sanalar: eskidan yangiga, oxirgisi doim bugun.
  static List<DateTime> sampleDates(DateTime today, int days) {
    final step = math.max(1, (days / _maxSamples).ceil());
    return [
      for (var back = days - 1; back > 0; back -= step)
        DateTime(today.year, today.month, today.day - back),
      DateTime(today.year, today.month, today.day),
    ];
  }

  Future<List<ChartPoint>> load(String code, int days) async {
    final dates = sampleDates(_now(), days);
    final todayKey = _key(dates.last);
    final cache = _read(code);
    final found = <String, ChartPoint>{};
    final missing = <DateTime>[];

    for (final date in dates) {
      final hit = cache[_key(date)];
      if (hit == null) {
        missing.add(date);
      } else {
        found[_key(date)] = hit;
      }
    }

    AppException? failure;
    for (var i = 0; i < missing.length; i += _batchSize) {
      final batch = missing.skip(i).take(_batchSize).toList();
      var succeeded = 0;
      await Future.wait(
        batch.map((date) async {
          try {
            found[_key(date)] = await _fetchOn(code, date);
            succeeded++;
          } on AppException catch (e) {
            failure = e;
          }
        }),
      );
      // Butun paket yiqilsa (oflayn), qolganini kutib o'tirmaymiz.
      if (succeeded == 0 && failure != null) break;
    }

    // Bugungi qiymat hali o'zgarishi mumkin, uni saqlamaymiz.
    await _write(code, {...found}..remove(todayKey), dates.last);

    // Dam olish kunlari bir xil amal sanasi qaytadi — takrorlarni birlashtiramiz.
    final byEffectiveDate = {for (final p in found.values) p.date: p};
    final points = byEffectiveDate.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final error = failure;
    if (points.length < 2 && error != null) throw error;
    return points;
  }

  Future<void> clearCache() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(_prefix)) await _prefs.remove(key);
    }
  }

  Future<ChartPoint> _fetchOn(String code, DateTime date) async {
    final url = Uri.parse('$cbuBaseUrl$code/${_key(date)}/');
    final currency = decodeJsonList(
      await _api.get(url),
      Currency.tryParse,
    ).first;
    return ChartPoint(currency.date ?? date, currency.perUnit);
  }

  /// Saqlash formati: `{so'ralgan sana: [amal sanasi, qiymat]}`.
  Map<String, ChartPoint> _read(String code) {
    final raw = _prefs.getString('$_prefix$code');
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return {};
      final result = <String, ChartPoint>{};
      for (final entry in json.entries) {
        if (entry.value case [final String day, final num value]) {
          final date = DateTime.tryParse(day);
          if (date != null) {
            result[entry.key] = ChartPoint(date, value.toDouble());
          }
        }
      }
      return result;
    } on FormatException {
      return {};
    }
  }

  Future<void> _write(
    String code,
    Map<String, ChartPoint> fresh,
    DateTime today,
  ) async {
    if (fresh.isEmpty) return;
    final oldest = _key(
      DateTime(today.year, today.month, today.day - _keepDays),
    );
    // Parallel yuklanish yozganini yo'qotmaslik uchun qayta o'qiymiz.
    final merged = {..._read(code), ...fresh}
      ..removeWhere((day, _) => day.compareTo(oldest) < 0);
    await _prefs.setString(
      '$_prefix$code',
      jsonEncode({
        for (final e in merged.entries)
          e.key: [_key(e.value.date), e.value.value],
      }),
    );
  }

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(
    ref.watch(apiClientProvider),
    ref.watch(sharedPreferencesProvider),
    ref.watch(clockProvider),
  ),
);
