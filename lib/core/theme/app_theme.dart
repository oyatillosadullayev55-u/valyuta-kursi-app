import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Tanlanadigan urg'u ranglari. Tartibi saqlangan sozlama indeksiga bog'liq.
const accentColors = <({String name, Color color})>[
  (name: 'Binafsha', color: Colors.deepPurple),
  (name: "Ko'k", color: Colors.blue),
  (name: 'Feruza', color: Colors.teal),
  (name: 'Yashil', color: Colors.green),
  (name: "To'q sariq", color: Colors.orange),
  (name: 'Pushti', color: Colors.pink),
];

/// O'sish/tushish ranglari; har ikki mavzuda o'qiladigan kontrastda.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({required this.rise, required this.fall});

  static const light = MarketColors(
    rise: Color(0xFF1B7F3B),
    fall: Color(0xFFC62828),
  );
  static const dark = MarketColors(
    rise: Color(0xFF66D98A),
    fall: Color(0xFFFF8A80),
  );

  final Color rise;
  final Color fall;

  @override
  MarketColors copyWith({Color? rise, Color? fall}) =>
      MarketColors(rise: rise ?? this.rise, fall: fall ?? this.fall);

  @override
  MarketColors lerp(MarketColors? other, double t) => other == null
      ? this
      : MarketColors(
          rise: Color.lerp(rise, other.rise, t)!,
          fall: Color.lerp(fall, other.fall, t)!,
        );
}

extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get texts => Theme.of(this).textTheme;
  MarketColors get market => Theme.of(this).extension<MarketColors>()!;

  /// Qiymat ishorasiga mos rang.
  Color trendColor(double value) => value > 0
      ? market.rise
      : value < 0
      ? market.fall
      : colors.onSurfaceVariant;
}

ThemeData buildTheme(Brightness brightness, Color seed) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final radius = BorderRadius.circular(16);
  return ThemeData(
    colorScheme: scheme,
    extensions: [
      brightness == Brightness.light ? MarketColors.light : MarketColors.dark,
    ],
    appBarTheme: const AppBarTheme(centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radius),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    // Android: orqaga qaytish imo-ishorasini oldindan ko'rsatish;
    // qolgan platformalarda Material 3 "fade forwards".
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
