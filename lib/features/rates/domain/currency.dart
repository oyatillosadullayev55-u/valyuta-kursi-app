import 'package:flutter/foundation.dart';

/// Markaziy bank e'lon qilgan bitta valyuta kursi.
@immutable
class Currency {
  const Currency({
    required this.code,
    required this.name,
    required this.rate,
    required this.diff,
    this.nominal = 1,
    this.date,
  }) : assert(nominal > 0);

  final String code;
  final String name;

  /// [nominal] birlik uchun so'mdagi narx.
  final double rate;

  /// [nominal] birlik uchun kechagiga nisbatan o'zgarish.
  final double diff;
  final int nominal;

  /// Kurs amal qiladigan sana.
  final DateTime? date;

  /// 1 birlik valyutaning so'mdagi narxi.
  double get perUnit => rate / nominal;

  double get diffPerUnit => diff / nominal;

  /// Kechagiga nisbatan o'zgarish, foizda.
  double get changePercent {
    final previous = perUnit - diffPerUnit;
    return previous == 0 ? 0 : diffPerUnit / previous * 100;
  }

  /// cbu.uz formati. Kodi yoki kursi yaroqsiz yozuv uchun `null`.
  static Currency? tryParse(Map<String, dynamic> json) {
    final code = '${json['Ccy'] ?? ''}'.trim();
    final rate = double.tryParse('${json['Rate']}');
    if (code.isEmpty || rate == null || !rate.isFinite || rate <= 0) {
      return null;
    }
    final nominal = int.tryParse('${json['Nominal']}') ?? 1;
    final name = '${json['CcyNm_UZ'] ?? ''}'.trim();
    final diff = double.tryParse('${json['Diff']}');
    return Currency(
      code: code,
      name: name.isEmpty ? code : name,
      rate: rate,
      diff: diff != null && diff.isFinite ? diff : 0,
      nominal: nominal > 0 ? nominal : 1,
      date: parseCbuDate('${json['Date'] ?? ''}'),
    );
  }

  /// `28.11.2026` -> [DateTime].
  static DateTime? parseCbuDate(String text) {
    final parts = text.split('.');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (year < 1 || year > 9999 || month < 1 || month > 12 ||
        day < 1 || day > 31) {
      return null;
    }
    final date = DateTime(year, month, day);
    return date.day == day && date.month == month && date.year == year
        ? date
        : null;
  }
}
