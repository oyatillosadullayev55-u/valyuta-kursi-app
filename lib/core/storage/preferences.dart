import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `main()` ichida tayyor nusxa bilan almashtiriladi, shu sababli qolgan kod
/// sozlamalarni sinxron o'qiy oladi.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider override'),
);

/// Testlarda vaqtni boshqarish uchun.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
