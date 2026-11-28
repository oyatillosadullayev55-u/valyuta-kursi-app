import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/app/app_info.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/features/alerts/application/alerts_providers.dart';
import 'package:valyuta_kursi/features/crypto/data/crypto_repository.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/data/history_repository.dart';
import 'package:valyuta_kursi/features/rates/data/rates_repository.dart';
import 'package:valyuta_kursi/features/settings/application/settings_providers.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: const [
          _Section('Ko\'rinish'),
          _ThemeModeSelector(),
          SizedBox(height: 16),
          _AccentSelector(),
          _Section('Narx signallari'),
          _AlertsList(),
          _Section("Ma'lumotlar"),
          _DataTiles(),
          _Section('Ilova haqida'),
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text(AppInfo.name),
            subtitle: Text('Versiya ${AppInfo.version}'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: SectionTitle(title),
    );
  }
}

class _ThemeModeSelector extends ConsumerWidget {
  const _ThemeModeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
            value: ThemeMode.system,
            icon: Icon(Icons.brightness_auto),
            label: Text('Tizim'),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: Icon(Icons.light_mode),
            label: Text("Yorug'"),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: Icon(Icons.dark_mode),
            label: Text('Tun'),
          ),
        ],
        selected: {mode},
        onSelectionChanged: (s) =>
            ref.read(settingsProvider.notifier).setThemeMode(s.first),
      ),
    );
  }
}

class _AccentSelector extends ConsumerWidget {
  const _AccentSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(settingsProvider.select((s) => s.accentIndex));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(
        spacing: 4,
        children: [
          for (final (i, accent) in accentColors.indexed)
            IconButton(
              tooltip: accent.name,
              isSelected: selected == i,
              onPressed: () => ref.read(settingsProvider.notifier).setAccent(i),
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.color,
                  shape: BoxShape.circle,
                  border: selected == i
                      ? Border.all(color: context.colors.onSurface, width: 3)
                      : null,
                ),
                child: selected == i
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _AlertsList extends ConsumerWidget {
  const _AlertsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertsProvider).values;
    if (alerts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          "Signal yo'q. Valyuta sahifasida qo'shishingiz mumkin.",
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final alert in alerts)
          ListTile(
            leading: FlagCircle(alert.code, size: 40),
            title: Text('${alert.code} ${alert.condition}'),
            trailing: IconButton(
              tooltip: "O'chirish",
              icon: const Icon(Icons.delete_outline),
              onPressed: () =>
                  ref.read(alertsProvider.notifier).remove(alert.code),
            ),
          ),
      ],
    );
  }
}

class _DataTiles extends ConsumerWidget {
  const _DataTiles();

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Keshni tozalash'),
        content: const Text(
          "Saqlangan kurslar va grafiklar o'chiriladi. Internet bo'lmasa, "
          "qayta yuklanguncha oflayn ma'lumot qolmaydi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Tozalash'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final rates = ref.read(ratesRepositoryProvider);
    final history = ref.read(historyRepositoryProvider);
    final crypto = ref.read(cryptoRepositoryProvider);
    final notifier = ref.read(ratesProvider.notifier);
    await Future.wait([
      rates.clearCache(),
      history.clearCache(),
      crypto.clearCache(),
    ]);
    if (context.mounted) showMessage(context, 'Kesh tozalandi');
    await notifier.refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updatedAt = ref.watch(
      ratesProvider.select((s) => s.snapshot?.updatedAt),
    );
    return Column(
      children: [
        const ListTile(
          leading: Icon(Icons.account_balance_outlined),
          title: Text('Manba'),
          subtitle: Text(
            "O'zbekiston Respublikasi Markaziy banki (cbu.uz), CoinGecko",
          ),
        ),
        ListTile(
          leading: const Icon(Icons.schedule),
          title: const Text('Oxirgi yangilanish'),
          subtitle: Text(
            updatedAt == null ? "Noma'lum" : formatDateTime(updatedAt),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.delete_sweep_outlined),
          title: const Text('Keshni tozalash'),
          subtitle: const Text("Saqlangan kurslar va grafiklar o'chiriladi"),
          onTap: () => _clearCache(context, ref),
        ),
      ],
    );
  }
}
