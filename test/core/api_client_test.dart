import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';

import '../helpers.dart';

void main() {
  final url = Uri.parse('https://example.test/');

  test('UTF-8 javobni qaytaradi', () async {
    final api = testApi((_) async => jsonResponse('so‘m'));
    expect(await api.get(url), 'so‘m');
  });

  test('5xx va tarmoq xatosida qayta urinadi', () async {
    var calls = 0;
    final api = testApi((_) async {
      calls++;
      if (calls == 1) throw http.ClientException('uzildi');
      if (calls == 2) return jsonResponse('', 503);
      return jsonResponse('ok');
    });
    expect(await api.get(url), 'ok');
    expect(calls, 3);
  });

  test('urinishlar tugasa oxirgi xato chiqadi', () async {
    var calls = 0;
    final api = testApi((_) async {
      calls++;
      return jsonResponse('', 500);
    });
    await expectLater(api.get(url), throwsA(isA<ServerException>()));
    expect(calls, 3);
  });

  for (final (status, matcher) in [
    (404, isA<ServerException>()),
    (429, isA<RateLimitException>()),
  ]) {
    test('$status da qayta urinmaydi', () async {
      var calls = 0;
      final api = testApi((_) async {
        calls++;
        return jsonResponse('', status);
      });
      await expectLater(api.get(url), throwsA(matcher));
      expect(calls, 1);
    });
  }

  group('decodeJsonList', () {
    int? parse(Map<String, dynamic> json) => json['v'] as int?;

    test('buzuq elementlarni tashlab yuboradi', () {
      expect(decodeJsonList('[{"v":1}, 2, {"x":1}, {"v":3}]', parse), [1, 3]);
    });

    for (final body in ['<html>', '{}', '[]', '[1,2]']) {
      test('"$body" uchun DataFormatException', () {
        expect(
          () => decodeJsonList(body, parse),
          throwsA(isA<DataFormatException>()),
        );
      });
    }
  });
}
