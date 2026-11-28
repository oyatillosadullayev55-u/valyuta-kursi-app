import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';

/// Resurs holatiga qarab skelet, xato yoki kontentni ko'rsatadi.
class ResourceView<T> extends StatelessWidget {
  const ResourceView({
    required this.state,
    required this.onRetry,
    required this.builder,
    super.key,
  });

  final ResourceState<T> state;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, Snapshot<T> snapshot) builder;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    if (snapshot != null) return builder(context, snapshot);
    if (state.isLoading) return const SkeletonList();
    return ErrorView(
      message: state.error?.message ?? "Ma'lumot yo'q",
      onRetry: onRetry,
    );
  }
}

/// Yuklanayotganda ko'rsatiladigan "skelet" ro'yxat.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Animatsiyalarni kamaytirish" yoqilgan bo'lsa miltillamaydi.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.surfaceContainerHighest;

    Widget box(double width, double height, {bool circle = false}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(8),
      ),
    );

    return Semantics(
      label: 'Yuklanmoqda',
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: 9,
          itemBuilder: (context, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                box(44, 44, circle: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      box(140, 14),
                      const SizedBox(height: 8),
                      box(60, 10),
                    ],
                  ),
                ),
                box(70, 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 56, color: context.colors.outline),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Qayta urinish'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({required this.icon, required this.message, super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        children: [
          Icon(icon, size: 48, color: context.colors.outline),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class StatusBanner extends StatelessWidget {
  const StatusBanner(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: cs.errorContainer,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: context.texts.bodySmall?.copyWith(color: cs.onErrorContainer),
        ),
      ),
    );
  }
}
