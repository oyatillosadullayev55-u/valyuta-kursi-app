import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';

/// Keng ekranlarda kontentni markazda, o'qishga qulay enlikda ushlaydi.
class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, super.key});

  static const maxWidth = 720.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Asosiy qiymatlar uchun gradientli karta. Ichidagi matn va ikonlar
/// avtomatik ravishda `onPrimary` rangida chiqadi.
class HeroCard extends StatelessWidget {
  const HeroCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, Color.lerp(cs.primary, cs.tertiary, 0.6)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: cs.onPrimary),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: cs.onPrimary),
          child: child,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    // container: aks holda "sarlavha" belgisi ota blokka yopishib qoladi.
    return Semantics(
      container: true,
      header: true,
      child: Text(
        text,
        style: context.texts.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Bitta qatorga sig'masa kichrayadigan katta qiymat.
class FittedValue extends StatelessWidget {
  const FittedValue(
    this.text, {
    super.key,
    this.style,
    this.alignment = Alignment.centerLeft,
  });

  final String text;
  final TextStyle? style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, style: style),
    );
  }
}

void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        persist: false,
        duration: Duration(seconds: action == null ? 2 : 5),
      ),
    );
}
