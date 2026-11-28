import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';

/// Hamyondagi bitta valyuta.
class Holding {
  const Holding({
    required this.code,
    required this.amount,
    required this.value,
  });

  final String code;
  final double amount;

  /// So'mdagi qiymat; kursi topilmasa `null`.
  final double? value;
}

class PortfolioSlice {
  const PortfolioSlice({required this.label, required this.share});

  final String label;

  /// 0..1 oralig'idagi ulush.
  final double share;
}

/// Hamyonning joriy kurslar bo'yicha bahosi.
class Portfolio {
  const Portfolio._({
    required this.holdings,
    required this.total,
    required this.dayChange,
  });

  factory Portfolio.evaluate(Map<String, double> amounts, RateTable table) {
    var total = 0.0;
    var dayChange = 0.0;
    final holdings = <Holding>[];
    for (final MapEntry(key: code, value: amount) in amounts.entries) {
      final rate = table.rateOf(code);
      final value = rate == null ? null : amount * rate;
      total += value ?? 0;
      dayChange += amount * (table[code]?.diffPerUnit ?? 0);
      holdings.add(Holding(code: code, amount: amount, value: value));
    }
    holdings.sort((a, b) => (b.value ?? 0).compareTo(a.value ?? 0));
    return Portfolio._(
      holdings: List.unmodifiable(holdings),
      total: total,
      dayChange: dayChange,
    );
  }

  static const otherLabel = 'Boshqa';

  final List<Holding> holdings;
  final double total;

  /// Kechagiga nisbatan o'zgarish, so'mda.
  final double dayChange;

  double get dayChangePercent {
    final previous = total - dayChange;
    return previous == 0 ? 0 : dayChange / previous * 100;
  }

  /// Diagramma uchun eng katta [limit] ta ulush va qolgani bitta bo'lakda.
  List<PortfolioSlice> slices({int limit = 5}) {
    if (total <= 0) return const [];
    final valued = holdings.where((h) => (h.value ?? 0) > 0).toList();
    final rest = valued.skip(limit).fold<double>(0, (sum, h) => sum + h.value!);
    return [
      for (final h in valued.take(limit))
        PortfolioSlice(label: h.code, share: h.value! / total),
      if (rest > 0) PortfolioSlice(label: otherLabel, share: rest / total),
    ];
  }
}
