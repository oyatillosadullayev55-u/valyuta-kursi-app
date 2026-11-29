import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';

/// Ichidagi [StaggeredItem] larni ketma-ket (to'lqinsimon) paydo qiladi.
///
/// Butun ro'yxat uchun bitta controller ishlaydi va faqat bir marta: undan
/// keyin qurilgan elementlar (masalan, aylantirilganda yoki filtrlanganda)
/// animatsiyasiz chiqadi.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({required this.child, super.key});

  static const _duration = Duration(milliseconds: 700);

  final Widget child;

  static Animation<double>? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EntranceScope>()?.animation;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: StaggeredEntrance._duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (Motion.isReduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _EntranceScope(animation: _controller, child: widget.child);
}

class _EntranceScope extends InheritedWidget {
  const _EntranceScope({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_EntranceScope old) => old.animation != animation;
}

/// [StaggeredEntrance] ichida [index] tartibida pastdan suzib chiqadi.
class StaggeredItem extends StatelessWidget {
  const StaggeredItem({required this.index, required this.child, super.key});

  /// Shundan keyingi elementlar bir vaqtda chiqadi — uzun ro'yxat kutib
  /// qolmasin.
  static const _maxStaggered = 8;
  static const _step = 0.06;
  static const _span = 0.5;

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final parent = StaggeredEntrance._of(context);
    if (parent == null || parent.isCompleted) return child;

    final start = index.clamp(0, _maxStaggered) * _step;
    final curve = CurveTween(
      curve: Interval(start, start + _span, curve: Motion.enter),
    );
    return FadeTransition(
      opacity: parent.drive(curve),
      child: SlideTransition(
        position: parent.drive(
          Tween(begin: const Offset(0, 0.12), end: Offset.zero).chain(curve),
        ),
        child: child,
      ),
    );
  }
}
