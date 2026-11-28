import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/features/alerts/application/alerts_providers.dart';
import 'package:valyuta_kursi/features/alerts/presentation/alert_dialog.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';

/// Valyuta sahifasidagi signal boshqaruvi.
class AlertCard extends ConsumerWidget {
  const AlertCard({required this.currency, super.key});

  final Currency currency;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(alertsProvider.notifier);
    final result = await showPriceAlertDialog(
      context,
      currency: currency,
      initial: ref.read(alertsProvider)[currency.code],
    );
    if (result != null) notifier.save(result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alert = ref.watch(alertsProvider.select((a) => a[currency.code]));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    alert == null
                        ? 'Kurs kerakli darajaga yetganda xabar oling. '
                              'Signal ilova ochiq paytda tekshiriladi.'
                        : 'Signal: ${alert.condition}',
                  ),
                ),
              ],
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                if (alert != null)
                  TextButton(
                    onPressed: () =>
                        ref.read(alertsProvider.notifier).remove(currency.code),
                    child: const Text("O'chirish"),
                  ),
                TextButton(
                  onPressed: () => _edit(context, ref),
                  child: Text(alert == null ? "Qo'shish" : "O'zgartirish"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
