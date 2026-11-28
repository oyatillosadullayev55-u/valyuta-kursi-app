import 'package:shared_preferences/shared_preferences.dart';

typedef CachedText = ({String body, DateTime? savedAt});

/// Server javobini saqlangan vaqti bilan birga keshlaydi.
class TextCache {
  const TextCache(this._prefs, {required this.key});

  final SharedPreferences _prefs;
  final String key;

  String get _timeKey => '${key}_time';

  CachedText? read() {
    final body = _prefs.getString(key);
    if (body == null) return null;
    final millis = _prefs.getInt(_timeKey);
    return (
      body: body,
      savedAt: millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis),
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
