import 'package:flutter_test/flutter_test.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';

void main() {
  test('tiny cross rates remain distinct from zero and unavailable data', () {
    expect(formatQuote(0.00001235), '0.00001235');
    expect(double.parse(formatQuote(1e-11)), 1e-11);
    expect(formatQuote(null), '—');
    expect(formatQuote(double.infinity), '—');
    expect(formatQuote(24000), '24 000.00');
    expect(formatQuote(0), '0.0000');
  });
}
