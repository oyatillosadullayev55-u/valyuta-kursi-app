import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

typedef CurrencyPair = ({String from, String to});

/// Konvertorda oxirgi tanlangan juftlik.
class ConverterPairNotifier extends Notifier<CurrencyPair> {
  static const _fromKey = 'conv_from';
  static const _toKey = 'conv_to';

  @override
  CurrencyPair build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return (
      from: prefs.getString(_fromKey) ?? 'USD',
      to: prefs.getString(_toKey) ?? baseCode,
    );
  }

  /// Ikkinchi tomondagi valyuta tanlansa, juftlik joyi almashadi.
  void setFrom(String code) =>
      _commit((from: code, to: code == state.to ? state.from : state.to));

  void setTo(String code) =>
      _commit((from: code == state.from ? state.to : state.from, to: code));

  void swap() => _commit((from: state.to, to: state.from));

  void _commit(CurrencyPair pair) {
    state = pair;
    final prefs = ref.read(sharedPreferencesProvider);
    unawaited(prefs.setString(_fromKey, pair.from));
    unawaited(prefs.setString(_toKey, pair.to));
  }
}

final converterPairProvider =
    NotifierProvider<ConverterPairNotifier, CurrencyPair>(
      ConverterPairNotifier.new,
    );
