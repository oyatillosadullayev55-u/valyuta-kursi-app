import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/format/flags.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';

/// [text] da `|` kursor o'rnini bildiradi.
TextEditingValue value(String text) {
  final cursor = text.indexOf('|');
  final plain = text.replaceFirst('|', '');
  return TextEditingValue(
    text: plain,
    selection: TextSelection.collapsed(
      offset: cursor < 0 ? plain.length : cursor,
    ),
  );
}

String render(TextEditingValue v) =>
    v.text.replaceRange(v.selection.end, v.selection.end, '|');

String edit(String from, String to) => render(
  const AmountInputFormatter().formatEditUpdate(value(from), value(to)),
);

void main() {
  group('formatNumber', () {
    test('guruhlaydi va aniqlikni qiymatga qarab tanlaydi', () {
      expect(formatNumber(1234567.891), '1 234 567.89');
      expect(formatNumber(-1234567.891), '-1 234 567.89');
      expect(formatNumber(0.5), '0.5000');
      expect(formatNumber(100, digits: 0), '100');
    });

    test('chekka holatlar', () {
      expect(formatNumber(double.nan), '—');
      expect(formatNumber(double.infinity), '—');
      expect(formatNumber(-0.001, digits: 2), '0.00');
    });

    test('formatPlain ortiqcha nollarni olib tashlaydi', () {
      expect(formatPlain(1500), '1 500');
      expect(formatPlain(0.5), '0.5');
      expect(formatPlain(100.10), '100.1');
    });

    test('formatPercent ishora qo\'yadi', () {
      expect(formatPercent(1.5), '+1.50%');
      expect(formatPercent(-1.5), '-1.50%');
      expect(formatPercent(0), '0.00%');
      expect(formatPercent(0.0001), '0.00%');
    });

    test('sanalar', () {
      final date = DateTime(2026, 3, 5, 7, 9);
      expect(formatDate(date), '05.03.2026');
      expect(formatDateTime(date), '05.03.2026 07:09');
    });
  });

  group('parseAmount', () {
    test('bo\'shliq va vergulni qabul qiladi', () {
      expect(parseAmount('1 000,5'), 1000.5);
      expect(parseAmount('12.'), 12);
    });

    test('noto\'g\'ri qiymatni rad etadi', () {
      expect(parseAmount(''), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount('-5'), isNull);
      expect(parseAmount('Infinity'), isNull);
    });
  });

  group('AmountInputFormatter', () {
    test('yozish paytida guruhlaydi', () {
      expect(edit('100|', '1000|'), '1 000|');
      expect(edit('999 999|', '999 9991|'), '9 999 991|');
    });

    test('o\'rtada yozilganda kursor joyida qoladi', () {
      expect(edit('1 |000', '1 5|000'), '15| 000');
    });

    test('vergul nuqtaga aylanadi, boshidagi nuqtaga 0 qo\'shiladi', () {
      expect(edit('5|', '5,|'), '5.|');
      expect(edit('|', '.|'), '0.|');
    });

    test('ikkinchi ajratkich va harflar rad etiladi', () {
      expect(edit('1.5|', '1.5.|'), '1.5|');
      expect(edit('1.5|', '1.5,|'), '1.5|');
      expect(edit('15|', '15a|'), '15|');
    });

    test('nusxalab qo\'yilgan guruhli sonlar', () {
      expect(edit('|', '1,234.56|'), '1 234.56|');
      expect(edit('|', '1.234,56|'), '1 234.56|');
      expect(edit('|', '1,000,000|'), '1 000 000|');
    });

    test('juda uzun qiymat cheklanadi', () {
      final long = '9' * 16;
      expect(edit('|', '$long|'), '|');
    });
  });

  test('flagOf', () {
    expect(flagOf('USD'), '🇺🇸');
    expect(flagOf('EUR'), '🇪🇺');
    expect(flagOf('1'), '🏳️');
    expect(flagOf('12X'), '🏳️');
  });
}
