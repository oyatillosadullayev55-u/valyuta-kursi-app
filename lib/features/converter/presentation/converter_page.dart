import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/core/motion/animated_number.dart';
import 'package:valyuta_kursi/core/motion/motion.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/layout.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/converter/application/converter_providers.dart';
import 'package:valyuta_kursi/features/rates/application/rates_providers.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/presentation/currency_picker.dart';

const _quickAmounts = [1.0, 10.0, 100.0, 1000.0, 10000.0];

class ConverterPage extends ConsumerStatefulWidget {
  const ConverterPage({super.key});

  @override
  ConsumerState<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends ConsumerState<ConverterPage> {
  final _amount = TextEditingController(text: '1');

  /// Almashtirish tugmasi har bosilganda yarim aylanadi.
  double _swapTurns = 0;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResourceView<RateTable>(
      state: ref.watch(ratesProvider),
      onRetry: ref.read(ratesProvider.notifier).refresh,
      builder: (context, snapshot) => _content(context, snapshot.data),
    );
  }

  Widget _content(BuildContext context, RateTable table) {
    final saved = ref.watch(converterPairProvider);
    final favorites = ref.watch(favoritesProvider);
    // Saqlangan valyuta jadvaldan yo'qolgan bo'lsa, so'mga qaytamiz.
    final from = table.supports(saved.from) ? saved.from : baseCode;
    final to = table.supports(saved.to) ? saved.to : baseCode;
    final others = [
      for (final code in favorites)
        if (code != from && table.supports(code)) code,
    ]..sort();

    Future<void> pick(String selected, void Function(String) apply) async {
      final code = await showCurrencyPicker(
        context,
        table: table,
        selected: selected,
      );
      if (mounted && code != null) apply(code);
    }

    final pair = ref.read(converterPairProvider.notifier);

    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.all(16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [AmountInputFormatter()],
            style: context.texts.headlineSmall,
            decoration: InputDecoration(
              labelText: 'Miqdor',
              prefixIcon: const Icon(Icons.calculate_outlined),
              suffixText: from,
              suffixIcon: IconButton(
                tooltip: 'Miqdorni tozalash',
                icon: const Icon(Icons.clear),
                onPressed: _amount.clear,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final value in _quickAmounts)
                ActionChip(
                  label: Text(formatNumber(value, digits: 0)),
                  onPressed: () =>
                      _amount.text = AmountInputFormatter.format(value),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CurrencySelector(
                  label: 'Beriladi',
                  code: from,
                  onTap: () => pick(from, pair.setFrom),
                ),
              ),
              IconButton(
                tooltip: 'Almashtirish',
                onPressed: () {
                  setState(() => _swapTurns += 0.5);
                  pair.swap();
                },
                icon: AnimatedRotation(
                  turns: _swapTurns,
                  duration: Motion.of(context, Motion.medium),
                  curve: Motion.standard,
                  child: const Icon(Icons.swap_horiz),
                ),
              ),
              Expanded(
                child: _CurrencySelector(
                  label: 'Olinadi',
                  code: to,
                  onTap: () => pick(to, pair.setTo),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ListenableBuilder(
            listenable: _amount,
            builder: (context, _) {
              final amount = parseAmount(_amount.text);
              if (amount == null) {
                return const Text('Hisoblash uchun miqdor kiriting');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ResultCard(table: table, amount: amount, from: from, to: to),
                  const SizedBox(height: 24),
                  const SectionTitle('Sevimli valyutalarda'),
                  const SizedBox(height: 8),
                  if (others.isEmpty)
                    Text(
                      'Kurslar sahifasida yulduzcha bosib sevimli valyutalar '
                      "qo'shing — natija bu yerda hammasida birdan ko'rinadi.",
                      style: context.texts.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  for (final code in others)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FlagCircle(code, size: 40),
                      title: Text(
                        code,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Text(
                        formatQuote(table.convert(amount, from, code)),
                        style: context.texts.titleMedium,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.table,
    required this.amount,
    required this.from,
    required this.to,
  });

  final RateTable table;
  final double amount;
  final String from;
  final String to;

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showMessage(context, 'Nusxalandi');
  }

  @override
  Widget build(BuildContext context) {
    final converted = table.convert(amount, from, to);
    if (converted == null) {
      return const Text('Natijani hisoblab bo‘lmadi. Miqdorni tekshiring.');
    }
    final result = formatQuote(converted);
    final unit = formatQuote(table.convert(1, from, to));
    final date = table.effectiveDate;
    final onPrimary = context.colors.onPrimary;

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${formatPlain(amount)} $from ='),
              if (date != null)
                Text('MB kursi · ${formatDate(date)}',
                    style: context.texts.bodySmall?.copyWith(color: onPrimary)),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedNumber(
              value: converted,
              format: (v) => '${formatQuote(v)} $to',
              duration: Motion.medium,
              style: context.texts.headlineLarge?.copyWith(
                color: onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '1 $from = $unit $to',
                  style: context.texts.bodySmall?.copyWith(color: onPrimary),
                ),
              ),
              IconButton(
                tooltip: 'Natijani nusxalash',
                color: onPrimary,
                icon: const Icon(Icons.copy),
                onPressed: () => _copy(context, result),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurrencySelector extends StatelessWidget {
  const _CurrencySelector({
    required this.label,
    required this.code,
    required this.onTap,
  });

  final String label;
  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  FlagCircle(code, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      code,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
