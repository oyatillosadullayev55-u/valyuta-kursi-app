import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/features/alerts/domain/price_alert.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

/// Valyuta kodi bo'yicha signallar (har valyutaga bittadan).
class AlertsNotifier extends Notifier<Map<String, PriceAlert>> {
  static const _key = 'alerts';

  @override
  Map<String, PriceAlert> build() {
    final stored =
        ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];
    return Map.unmodifiable({
      for (final alert in stored.map(PriceAlert.tryDecode).nonNulls)
        alert.code: alert,
    });
  }

  void save(PriceAlert alert) => _commit({...state, alert.code: alert});

  void remove(String code) => removeAll({code});

  void removeAll(Set<String> codes) =>
      _commit({...state}..removeWhere((code, _) => codes.contains(code)));

  void _commit(Map<String, PriceAlert> next) {
    state = Map.unmodifiable(next);
    unawaited(
      ref.read(sharedPreferencesProvider).setStringList(_key, [
        for (final alert in next.values) alert.encode(),
      ]),
    );
  }
}

final alertsProvider =
    NotifierProvider<AlertsNotifier, Map<String, PriceAlert>>(
      AlertsNotifier.new,
    );

/// Yangi kurslar kelganda signallarni tekshiradi. Ishga tushgani o'chiriladi
/// va UI ko'rsatguncha navbatda turadi.
class AlertMonitor extends Notifier<List<AlertHit>> {
  @override
  List<AlertHit> build() {
    ref.listen(ratesProvider, (_, next) {
      final snapshot = next.snapshot;
      // Eski (keshdagi) kurs bo'yicha signal bermaymiz.
      if (snapshot != null && !snapshot.fromCache) _check(snapshot.data);
    });
    return const [];
  }

  void clear() => state = const [];

  void _check(RateTable table) {
    final hits = <AlertHit>[];
    for (final alert in ref.read(alertsProvider).values) {
      final rate = table.rateOf(alert.code);
      if (rate != null && alert.isReached(rate)) {
        hits.add(AlertHit(alert, rate));
      }
    }
    if (hits.isEmpty) return;
    ref.read(alertsProvider.notifier).removeAll({
      for (final hit in hits) hit.alert.code,
    });
    state = [...state, ...hits];
  }
}

final alertMonitorProvider = NotifierProvider<AlertMonitor, List<AlertHit>>(
  AlertMonitor.new,
);
