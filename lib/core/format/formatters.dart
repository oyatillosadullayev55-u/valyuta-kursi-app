final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

/// Raqamni `12 017.70` ko'rinishida yozadi. [digits] berilmasa kichik
/// qiymatlar uchun 4, qolganlari uchun 2 xona.
String formatNumber(double value, {int? digits}) {
  if (!value.isFinite) return '—';
  final precision = digits ?? (value.abs() < 10 ? 4 : 2);
  var text = value.toStringAsFixed(precision);
  // "-0.00" chiqmasin.
  if (text.startsWith('-') && double.parse(text) == 0) {
    text = text.substring(1);
  }
  final parts = text.split('.');
  final integer = parts.first.replaceAll(_thousands, ' ');
  return parts.length == 1 ? integer : '$integer.${parts[1]}';
}

/// Ortiqcha nollarsiz: `1 500`, `0.5`.
String formatPlain(double value, {int maxDigits = 8}) {
  final text = formatNumber(value, digits: maxDigits);
  if (!text.contains('.')) return text;
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Musbat qiymat oldiga `+` qo'yadi (yaxlitlaganda nolga aylanmasa).
String formatSigned(double value, {int? digits}) {
  final text = formatNumber(value, digits: digits);
  final shown = double.tryParse(text.replaceAll(' ', ''));
  return shown != null && shown > 0 ? '+$text' : text;
}

String formatPercent(double value) => '${formatSigned(value, digits: 2)}%';

String formatSom(double value, {int? digits}) =>
    "${formatNumber(value, digits: digits)} so'm";

String _two(int n) => n.toString().padLeft(2, '0');

String formatDayMonth(DateTime d) => '${_two(d.day)}.${_two(d.month)}';

String formatDate(DateTime d) => '${formatDayMonth(d)}.${d.year}';

String formatDateTime(DateTime d) =>
    '${formatDate(d)} ${_two(d.hour)}:${_two(d.minute)}';

String formatDayMonthTime(DateTime d) =>
    '${formatDayMonth(d)} ${_two(d.hour)}:${_two(d.minute)}';

/// Preserve significant figures for small cross-rates.
String formatQuote(double? value) {
  if (value == null || !value.isFinite) return '—';
  final magnitude = value.abs();
  if (magnitude >= 1e21 || (magnitude > 0 && magnitude < 1e-8)) {
    return value.toStringAsExponential(5);
  }
  if (magnitude > 0 && magnitude < 0.01) return formatPlain(value);
  return formatNumber(value);
}
