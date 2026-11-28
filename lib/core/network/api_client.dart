import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:valyuta_kursi/core/error/app_exception.dart';

/// HTTP ustidagi yupqa qatlam: timeout, qayta urinish, status tekshiruvi va
/// xatolarni [AppException] ga aylantirish.
class ApiClient {
  ApiClient(
    this._client, {
    this.timeout = const Duration(seconds: 12),
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 600),
  });

  final http.Client _client;
  final Duration timeout;
  final int maxRetries;

  /// Birinchi qayta urinishdan oldingi kutish; keyingilarida ikki baravar.
  final Duration retryDelay;

  /// Javob tanasini UTF-8 matn sifatida qaytaradi.
  Future<String> get(Uri url) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _getOnce(url);
      } on AppException catch (e) {
        if (!e.isRetryable || attempt >= maxRetries) rethrow;
        await Future<void>.delayed(retryDelay * (1 << attempt));
      }
    }
  }

  Future<String> _getOnce(Uri url) async {
    final http.Response response;
    try {
      response = await _client
          .get(url, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException catch (e) {
      throw RequestTimeoutException(e);
    } on Exception catch (e) {
      throw NetworkException(e);
    }

    if (response.statusCode == 429) throw const RateLimitException();
    if (response.statusCode != 200) {
      throw ServerException(response.statusCode);
    }
    try {
      return utf8.decode(response.bodyBytes);
    } on FormatException catch (e) {
      throw DataFormatException(e);
    }
  }
}

/// JSON massivini obyektlar ro'yxatiga aylantiradi. Buzuq elementlar
/// tashlab yuboriladi; birorta ham yaroqlisi bo'lmasa — xato.
List<T> decodeJsonList<T extends Object>(
  String body,
  T? Function(Map<String, dynamic> json) parse,
) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException catch (e) {
    throw DataFormatException(e);
  }
  if (decoded is! List<Object?>) {
    throw const DataFormatException('JSON massiv kutilgan edi');
  }
  final items = <T>[];
  for (final element in decoded) {
    if (element is! Map<String, dynamic>) continue;
    final item = parse(element);
    if (item != null) items.add(item);
  }
  if (items.isEmpty) throw const DataFormatException("Ro'yxat bo'sh");
  return items;
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(httpClientProvider)),
);
