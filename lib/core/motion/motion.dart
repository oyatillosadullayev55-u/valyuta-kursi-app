import 'package:flutter/material.dart';

/// Ilova bo'ylab yagona harakat tili (Material 3 motion tokenlari).
///
/// Tizimda "animatsiyalarni kamaytirish" yoqilgan bo'lsa, [of] nol qaytaradi
/// va barcha animatsiyalar darhol yakunlanadi.
abstract final class Motion {
  static const short = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 300);
  static const long = Duration(milliseconds: 500);
  static const extraLong = Duration(milliseconds: 800);

  /// Ekranga kirib kelayotgan elementlar uchun.
  static const enter = Curves.easeOutCubic;

  /// Joyida o'zgarayotgan elementlar uchun.
  static const standard = Curves.easeInOutCubicEmphasized;

  static bool isReduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      isReduced(context) ? Duration.zero : duration;
}
