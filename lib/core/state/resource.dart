import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/error/app_exception.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';

/// Ma'lumot va uning kelib chiqishi.
@immutable
class Snapshot<T> {
  const Snapshot(this.data, {this.updatedAt, this.fromCache = false});

  final T data;
  final DateTime? updatedAt;
  final bool fromCache;
}

/// Masofaviy resurs holati: eski ma'lumot, yuklanish va xato bir vaqtda
/// mavjud bo'lishi mumkin.
@immutable
class ResourceState<T> {
  const ResourceState({this.snapshot, this.isLoading = false, this.error});

  final Snapshot<T>? snapshot;
  final bool isLoading;
  final AppException? error;

  T? get data => snapshot?.data;

  /// Yangilash muvaffaqiyatsiz bo'ldi, ekranda saqlangan ma'lumot turibdi.
  bool get isStale => snapshot != null && error != null;
}

/// "Stale-while-revalidate": avval keshdagi ma'lumot darhol ko'rsatiladi,
/// keyin tarmoqdan yangisi olinadi.
abstract class ResourceNotifier<T> extends Notifier<ResourceState<T>> {
  Future<void>? _inFlight;

  /// Keshdagi nusxa. Yo'q yoki buzuq bo'lsa `null`.
  @protected
  Snapshot<T>? readCache();

  /// Tarmoqdan oladi va keshga yozadi.
  @protected
  Future<Snapshot<T>> fetch();

  @override
  ResourceState<T> build() {
    _inFlight = null;
    final cached = readCache();
    unawaited(Future<void>.microtask(refresh));
    return ResourceState<T>(snapshot: cached, isLoading: true);
  }

  /// Parallel chaqiruvlar bitta so'rovni kutadi.
  Future<void> refresh() {
    if (!ref.mounted) return Future<void>.value();
    return _inFlight ??= _load().whenComplete(() => _inFlight = null);
  }

  /// Ma'lumot eskirgan yoki oxirgi urinish xato bo'lsa yangilaydi.
  Future<void> refreshIfOlderThan(Duration maxAge) {
    final updatedAt = state.snapshot?.updatedAt;
    final isFresh =
        updatedAt != null &&
        state.error == null &&
        ref.read(clockProvider)().difference(updatedAt) < maxAge;
    return isFresh ? Future<void>.value() : refresh();
  }

  Future<void> _load() async {
    state = ResourceState<T>(snapshot: state.snapshot, isLoading: true);
    try {
      final latest = await fetch();
      if (!ref.mounted) return;
      state = ResourceState<T>(snapshot: latest);
    } on Object catch (e, stack) {
      if (e is! AppException) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: e, stack: stack),
        );
      }
      if (!ref.mounted) return;
      final previous = state.snapshot;
      state = ResourceState<T>(
        snapshot: previous == null
            ? null
            : Snapshot<T>(
                previous.data,
                updatedAt: previous.updatedAt,
                fromCache: true,
              ),
        error: e is AppException ? e : UnknownException(e),
      );
    }
  }
}
