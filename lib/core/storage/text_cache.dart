import 'package:shared_preferences/shared_preferences.dart';

typedef CachedText = ({String body, DateTime? savedAt});

/// Server javobini saqlangan vaqti bilan birga keshlaydi.
class TextCache {
  const TextCache(this._prefs, {required this.key});

  final SharedPreferences _prefs;
  final String key;

  String get _timeKey => '${key}_time';

  CachedText? read() {
    final body = _prefs.get(key);
    if (body is! String) return null;
    final millis = _prefs.get(_timeKey);
    // A malformed timestamp must not make an otherwise readable cache unusable.
    final valid = millis is int && millis >= 0 && millis <= 8640000000000000;
    return (
      body: body,
      savedAt: valid ? DateTime.fromMillisecondsSinceEpoch(millis) : null,
    );
  }

  Future<void> write(String body, DateTime savedAt) async {
    await _prefs.setString(key, body);
    await _prefs.setInt(_timeKey, savedAt.millisecondsSinceEpoch);
  }

  Future<void> clear() async {
    await _prefs.remove(key);
    await _prefs.remove(_timeKey);
  }
}
