import 'package:valyuta_kursi/core/format/flags.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

const _defaultCodes = ['USD', 'EUR', 'RUB'];

/// Ulashish uchun matn: sevimlilar, bo'lmasa USD/EUR/RUB.
String ratesShareText(RateTable table, Set<String> favorites) {
  final codes = favorites.isEmpty
      ? _defaultCodes
      : (favorites.toList()..sort());
  final date = table.effectiveDate;
  final buffer = StringBuffer('📊 Valyuta kurslari (MB)');
  if (date != null) buffer.write(' — ${formatDate(date)}');
  buffer.writeln();
  for (final code in codes) {
    final currency = table[code];
    if (currency == null) continue;
    buffer.writeln('${flagOf(code)} 1 $code = ${formatSom(currency.perUnit)}');
  }
  return buffer.toString().trim();
}
