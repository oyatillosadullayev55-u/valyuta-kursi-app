/// Ilovadagi barcha "kutilgan" xatolar. UI faqat [message] ni ko'rsatadi,
/// texnik tafsilot [cause] ichida qoladi.
sealed class AppException implements Exception {
  const AppException([this.cause]);

  final Object? cause;

  String get message;

  /// Qayta urinish natija berishi mumkinmi.
  bool get isRetryable => false;

  @override
  String toString() => '$runtimeType(${cause ?? message})';
}

final class NetworkException extends AppException {
  const NetworkException([super.cause]);

  @override
  String get message => "Internetga ulanib bo'lmadi. Aloqani tekshiring.";

  @override
  bool get isRetryable => true;
}

final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([super.cause]);

  @override
  String get message => "Server javob bermadi. Birozdan so'ng urinib ko'ring.";

  @override
  bool get isRetryable => true;
}

final class ServerException extends AppException {
  const ServerException(this.statusCode);

  final int statusCode;

  @override
  String get message => 'Server xatosi ($statusCode).';

  @override
  bool get isRetryable => statusCode >= 500;
}

final class RateLimitException extends AppException {
  const RateLimitException();

  @override
  String get message =>
      "So'rovlar ko'payib ketdi. Bir daqiqadan so'ng urining.";
}

final class DataFormatException extends AppException {
  const DataFormatException([super.cause]);

  @override
  String get message => "Serverdan noto'g'ri ma'lumot keldi.";
}

final class UnknownException extends AppException {
  const UnknownException([super.cause]);

  @override
  String get message => 'Kutilmagan xatolik yuz berdi.';
}
