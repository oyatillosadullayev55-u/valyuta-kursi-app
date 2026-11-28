import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';

/// Valyuta kodi -> miqdor. Saqlash formati: `KOD|miqdor`.
class WalletNotifier extends Notifier<Map<String, double>> {
  static const _key = 'wallet';

  @override
  Map<String, double> build() {
    final stored =
        ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];
    final result = <String, double>{};
    for (final line in stored) {
      if (line.split('|') case [final code, final text]) {
        final amount = double.tryParse(text);
        if (code.isNotEmpty && amount != null && amount > 0) {
          result[code] = amount;
        }
      }
    }
    return Map.unmodifiable(result);
  }

  /// Mavjud miqdorga qo'shadi.
  void add(String code, double amount) =>
      set(code, (state[code] ?? 0) + amount);

  /// Miqdorni o'rnatadi; nol yoki manfiy bo'lsa o'chiradi.
  void set(String code, double amount) {
    if (!amount.isFinite) return;
    final next = {...state};
    if (amount > 0) {
      next[code] = amount;
    } else {
      next.remove(code);
    }
    state = Map.unmodifiable(next);
    unawaited(
      ref.read(sharedPreferencesProvider).setStringList(_key, [
        for (final e in next.entries) '${e.key}|${e.value}',
      ]),
    );
  }

  void remove(String code) => set(code, 0);
}

final walletProvider = NotifierProvider<WalletNotifier, Map<String, double>>(
  WalletNotifier.new,
);
