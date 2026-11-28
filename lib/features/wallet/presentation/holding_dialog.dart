import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/format/amount_input.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/presentation/currency_picker.dart';

typedef HoldingInput = ({String code, double amount});

/// [editing] berilsa valyuta o'zgarmaydi, faqat miqdor tahrirlanadi.
Future<HoldingInput?> showHoldingDialog(
  BuildContext context, {
  required RateTable table,
  HoldingInput? editing,
}) {
  return showDialog<HoldingInput>(
    context: context,
    builder: (_) => _HoldingDialog(table: table, editing: editing),
  );
}

class _HoldingDialog extends StatefulWidget {
  const _HoldingDialog({required this.table, this.editing});

  final RateTable table;
  final HoldingInput? editing;

  @override
  State<_HoldingDialog> createState() => _HoldingDialogState();
}

class _HoldingDialogState extends State<_HoldingDialog> {
  late String _code =
      widget.editing?.code ?? (widget.table.supports('USD') ? 'USD' : baseCode);
  late final _amount = TextEditingController(
    text: switch (widget.editing) {
      null => '',
      final editing => AmountInputFormatter.format(editing.amount),
    },
  );
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final code = await showCurrencyPicker(
      context,
      table: widget.table,
      selected: _code,
    );
    if (code != null && mounted) setState(() => _code = code);
  }

  void _submit() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Musbat miqdor kiriting');
      return;
    }
    Navigator.pop(context, (code: _code, amount: amount));
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.editing == null;
    return AlertDialog(
      title: Text(isNew ? "Valyuta qo'shish" : "Miqdorni o'zgartirish"),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isNew ? _pick : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  FlagCircle(_code, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _code,
                      style: context.texts.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isNew) const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [AmountInputFormatter()],
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Miqdor',
              suffixText: _code,
              errorText: _error,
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
