import 'package:valyuta_kursi/features/rates/domain/currency.dart';

const baseCode = 'UZS';
const baseName = "O'zbek so'mi";

/// Bir kunlik kurslar jadvali va ular ustidagi hisob-kitoblar.
class RateTable {
  RateTable(List<Currency> currencies)
    : currencies = List.unmodifiable(currencies),
      _byCode = {for (final c in currencies) c.code: c};

  final List<Currency> currencies;
  final Map<String, Currency> _byCode;

  DateTime? get effectiveDate =>
      currencies.isEmpty ? null : currencies.first.date;

  Currency? operator [](String code) => _byCode[code];

  bool supports(String code) => code == baseCode || _byCode.containsKey(code);

  /// 1 birlik valyutaning so'mdagi narxi.
  double? rateOf(String code) => code == baseCode ? 1 : _byCode[code]?.perUnit;

  /// So'm orqali kross-kurs bilan o'giradi.
  double? convert(double amount, String from, String to) {
    final fromRate = rateOf(from);
    final toRate = rateOf(to);
    if (fromRate == null || toRate == null) return null;
    if (!amount.isFinite || !fromRate.isFinite || !toRate.isFinite ||
        fromRate <= 0 || toRate <= 0) {
      return null;
    }
    if (from == to) return amount;
    final result = amount * (fromRate / toRate);
    return result.isFinite ? result : null;
  }
}
