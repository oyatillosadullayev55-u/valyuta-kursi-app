import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';

@immutable
class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system, this.accentIndex = 0});

  final ThemeMode themeMode;
  final int accentIndex;

  Color get seedColor => accentColors[accentIndex].color;

  AppSettings copyWith({ThemeMode? themeMode, int? accentIndex}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    accentIndex: accentIndex ?? this.accentIndex,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.accentIndex == accentIndex;

  @override
  int get hashCode => Object.hash(themeMode, accentIndex);
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _themeKey = 'theme';
  static const _accentKey = 'accent';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final accent = prefs.getInt(_accentKey) ?? 0;
    return AppSettings(
      themeMode:
          ThemeMode.values.elementAtOrNull(prefs.getInt(_themeKey) ?? 0) ??
          ThemeMode.system,
      accentIndex: accent >= 0 && accent < accentColors.length ? accent : 0,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    unawaited(
      ref.read(sharedPreferencesProvider).setInt(_themeKey, mode.index),
    );
  }

  void setAccent(int index) {
    state = state.copyWith(accentIndex: index);
    unawaited(ref.read(sharedPreferencesProvider).setInt(_accentKey, index));
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
