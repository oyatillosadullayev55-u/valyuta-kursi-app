import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';

/// Holat almashganda (skelet → kontent → xato) yumshoq o'tish.
///
/// [stateKey] o'zgargandagina almashadi, kontent ichidagi oddiy
/// yangilanishlar animatsiya qilinmaydi.
class StateSwitcher extends StatelessWidget {
  const StateSwitcher({required this.stateKey, required this.child, super.key});

  final Object stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.medium),
      switchInCurve: Motion.enter,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}

/// Paydo bo'lganda/yo'qolganda balandligini silliq o'zgartiradi
/// (masalan, ogohlantirish chizig'i).
class RevealSwitcher extends StatelessWidget {
  const RevealSwitcher({required this.child, super.key});

  /// Yashirish uchun `null`.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.medium),
      switchInCurve: Motion.enter,
      switchOutCurve: Motion.enter,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: child ?? const SizedBox(width: double.infinity),
    );
  }
}

/// Belgi almashganda (masalan, yulduzcha) kichik "sakrash" effekti.
class PopSwitcher extends StatelessWidget {
  const PopSwitcher({required this.child, super.key});

  /// Almashish [child] ning `key` i bo'yicha aniqlanadi.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.medium),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: child,
    );
  }
}

/// IndexedStack: holatni saqlaydi, tanlangan sahifa almashganda esa uni
/// "fade through" uslubida ochadi.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack({
    required this.index,
    required this.children,
    super.key,
  });

  final int index;
  final List<Widget> children;

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.medium,
    value: 1,
  );

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (Motion.isReduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = _controller.drive(CurveTween(curve: Motion.enter));
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: curved.drive(Tween(begin: 0.97, end: 1)),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}
