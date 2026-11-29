import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/app/app_info.dart';
import 'package:valyuta_kursi/core/motion/transitions.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/alerts/application/alerts_providers.dart';
import 'package:valyuta_kursi/features/alerts/domain/price_alert.dart';
import 'package:valyuta_kursi/features/converter/presentation/converter_page.dart';
import 'package:valyuta_kursi/features/crypto/application/crypto_providers.dart';
import 'package:valyuta_kursi/features/crypto/presentation/crypto_page.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/presentation/rates_page.dart';
import 'package:valyuta_kursi/features/settings/presentation/settings_page.dart';
import 'package:valyuta_kursi/features/wallet/presentation/wallet_page.dart';

enum HomeTab {
  rates('Kurslar', Icons.currency_exchange, Icons.currency_exchange),
  converter('Konvertor', Icons.calculate_outlined, Icons.calculate),
  wallet(
    'Hamyon',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  crypto('Kripto', Icons.currency_bitcoin, Icons.currency_bitcoin),
  settings('Sozlamalar', Icons.settings_outlined, Icons.settings);

  const HomeTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  String get title => this == rates ? AppInfo.name : label;

  Widget get page => switch (this) {
    rates => const RatesPage(),
    converter => const ConverterPage(),
    wallet => const WalletPage(),
    crypto => const CryptoPage(),
    settings => const SettingsPage(),
  };
}

/// Shu enlikdan boshlab pastki panel o'rniga yon panel ishlatiladi.
const _railBreakpoint = 840.0;

const _ratesMaxAge = Duration(minutes: 30);
const _cryptoMaxAge = Duration(minutes: 5);

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  late final AppLifecycleListener _lifecycle;
  HomeTab _tab = HomeTab.rates;

  /// Ko'rilmagan bo'limlar qurilmaydi (va so'rov yubormaydi).
  final Set<HomeTab> _visited = {HomeTab.rates};

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshStale);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshStale() {
    unawaited(
      ref.read(ratesProvider.notifier).refreshIfOlderThan(_ratesMaxAge),
    );
    if (_visited.contains(HomeTab.crypto)) {
      unawaited(
        ref.read(cryptoProvider.notifier).refreshIfOlderThan(_cryptoMaxAge),
      );
    }
  }

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = HomeTab.values[index];
      _visited.add(_tab);
    });
  }

  void _showAlertHits(List<AlertHit>? _, List<AlertHit> hits) {
    if (hits.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hits.map((h) => '🔔 ${h.message}').join('\n')),
        duration: const Duration(seconds: 8),
        persist: false,
        showCloseIcon: true,
      ),
    );
    ref.read(alertMonitorProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(alertMonitorProvider, _showAlertHits);

    final ResourceState<Object?>? status = switch (_tab) {
      HomeTab.crypto => ref.watch(cryptoProvider),
      HomeTab.settings => null,
      _ => ref.watch(ratesProvider),
    };
    final isRefreshing =
        status != null && status.isLoading && status.snapshot != null;
    final wide = MediaQuery.sizeOf(context).width >= _railBreakpoint;

    final body = Column(
      children: [
        RevealSwitcher(
          child: (status?.isStale ?? false)
              ? StatusBanner(
                  key: const ValueKey('stale'),
                  "${status!.error!.message} Saqlangan ma'lumot "
                  "ko'rsatilmoqda.",
                )
              : null,
        ),
        Expanded(
          child: FadeIndexedStack(
            index: _tab.index,
            children: [
              for (final tab in HomeTab.values)
                _visited.contains(tab) ? tab.page : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_tab.title),
        actions: [
          if (status != null)
            IconButton(
              tooltip: 'Yangilash',
              onPressed: status.isLoading
                  ? null
                  : _tab == HomeTab.crypto
                  ? ref.read(cryptoProvider.notifier).refresh
                  : ref.read(ratesProvider.notifier).refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: SizedBox(
            height: 2,
            child: isRefreshing ? const LinearProgressIndicator() : null,
          ),
        ),
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab.index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  scrollable: true,
                  destinations: [
                    for (final tab in HomeTab.values)
                      NavigationRailDestination(
                        icon: Icon(tab.icon),
                        selectedIcon: Icon(tab.selectedIcon),
                        label: Text(tab.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab.index,
              onDestinationSelected: _select,
              destinations: [
                for (final tab in HomeTab.values)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: tab.label,
                  ),
              ],
            ),
    );
  }
}
