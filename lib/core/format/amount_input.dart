import 'package:flutter/services.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';

final _spaces = RegExp(r'\s');

/// `"1 000,5"` -> `1000.5`. Noto'g'ri yoki manfiy qiymat uchun `null`.
double? parseAmount(String text) {
  final normalized = text.replaceAll(_spaces, '').replaceAll(',', '.');
  final value = double.tryParse(normalized);
  return value == null || !value.isFinite || value < 0 ? null : value;
}

/// Yozish paytida xonalarni ajratadi (`1 000 000.5`) va kursorni saqlaydi.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();

  static const maxIntegerDigits = 15;
  static const maxDecimalDigits = 8;

  static final _valid = RegExp(r'^\d*(\.\d*)?$');
  static final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

  /// Tayyor qiymatni maydonga qo'yish uchun.
  static String format(double value) =>
      formatPlain(value, maxDigits: maxDecimalDigits);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var source = newValue.text;
    var cursor = newValue.selection.end;
    if (cursor < 0 || cursor > source.length) cursor = source.length;

    final pasted = source.length - oldValue.text.length > 1;
    if (pasted) {
      final cleaned = _stripGroupSeparators(source);
      if (cleaned != source) {
        source = cleaned;
        cursor = source.length;
      }
    }

    final raw = source.replaceAll(_spaces, '').replaceAll(',', '.');
    if (!_valid.hasMatch(raw)) return oldValue;

    final dot = raw.indexOf('.');
    var integer = dot < 0 ? raw : raw.substring(0, dot);
    final decimals = dot < 0 ? '' : raw.substring(dot + 1);
    if (integer.length > maxIntegerDigits ||
        decimals.length > maxDecimalDigits) {
      return oldValue;
    }

    // Kursordan oldingi "ma'noli" belgilar soni.
    var significant = source
        .substring(0, cursor)
        .replaceAll(_spaces, '')
        .length;
    if (integer.isEmpty && dot >= 0) {
      integer = '0';
      significant++;
    }

    final grouped = integer.replaceAll(_thousands, ' ');
    final result = dot < 0 ? grouped : '$grouped.$decimals';

    var offset = 0;
    for (var seen = 0; offset < result.length && seen < significant; offset++) {
      if (result[offset] != ' ') seen++;
    }
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  /// Nusxalab qo'yilgan `1,234.56` yoki `1,000,000` dagi guruh belgilarini
  /// olib tashlaydi.
  String _stripGroupSeparators(String text) {
    final comma = text.indexOf(',');
    final dot = text.indexOf('.');
    if (comma >= 0 && dot >= 0) {
      return text.replaceAll(comma < dot ? ',' : '.', '');
    }
    for (final separator in [',', '.']) {
      if (separator.allMatches(text).length > 1) {
        return text.replaceAll(separator, '');
      }
    }
    return text;
  }
}
