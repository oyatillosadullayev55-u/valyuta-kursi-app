import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/format/formatters.dart';
import 'package:valyuta_kursi/features/alerts/domain/price_alert.dart';
import 'package:valyuta_kursi/features/rates/domain/currency.dart';

Future<PriceAlert?> showPriceAlertDialog(
  BuildContext context, {
  required Currency currency,
  PriceAlert? initial,
}) {
  return showDialog<PriceAlert>(
    context: context,
    builder: (_) => _PriceAlertDialog(currency: currency, initial: initial),
  );
}

class _PriceAlertDialog extends StatefulWidget {
  const _PriceAlertDialog({required this.currency, this.initial});

  final Currency currency;
  final PriceAlert? initial;

  @override
  State<_PriceAlertDialog> createState() => _PriceAlertDialogState();
}

class _PriceAlertDialogState extends State<_PriceAlertDialog> {
  late final _target = TextEditingController(
    text: AmountInputFormatter.format(
      double.parse(
        (widget.initial?.target ?? widget.currency.perUnit).toStringAsFixed(2),
      ),
    ),
  );
  late bool _above = widget.initial?.above ?? true;
  String? _error;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  void _submit() {
    final target = parseAmount(_target.text);
    final rate = widget.currency.perUnit;
    if (target == null || target <= 0) {
      setState(() => _error = 'Musbat son kiriting');
      return;
    }
    final alert = PriceAlert(
      code: widget.currency.code,
      target: target,
      above: _above,
    );
    // Shart hozirning o'zida bajarilgan bo'lsa, signalning ma'nosi yo'q.
    if (alert.isReached(rate)) {
      setState(
        () => _error = _above
            ? 'Joriy kursdan (${formatNumber(rate)}) yuqori kiriting'
            : 'Joriy kursdan (${formatNumber(rate)}) past kiriting',
      );
      return;
    }
    Navigator.pop(context, alert);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.currency.code} signali'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('Oshsa')),
              ButtonSegment(value: false, label: Text('Tushsa')),
            ],
            selected: {_above},
            onSelectionChanged: (s) => setState(() {
              _above = s.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _target,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [AmountInputFormatter()],
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: "Maqsad kurs (so'm)",
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Bekor qilish'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Saqlash')),
      ],
    );
  }
}
