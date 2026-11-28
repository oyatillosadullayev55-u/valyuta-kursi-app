import 'package:flutter/material.dart';
import 'package:valyuta_kursi/core/widgets/badges.dart';
import 'package:valyuta_kursi/core/widgets/search_field.dart';
import 'package:valyuta_kursi/core/widgets/states.dart';
import 'package:valyuta_kursi/features/rates/domain/rate_table.dart';
import 'package:valyuta_kursi/features/rates/domain/rates_query.dart';

/// Qidiruvli valyuta tanlash oynasi. Tanlangan kodni qaytaradi.
Future<String?> showCurrencyPicker(
  BuildContext context, {
  required RateTable table,
  required String selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CurrencyPickerSheet(table: table, selected: selected),
  );
}

class _CurrencyPickerSheet extends StatefulWidget {
  const _CurrencyPickerSheet({required this.table, required this.selected});

  final RateTable table;
  final String selected;

  @override
  State<_CurrencyPickerSheet> createState() => _CurrencyPickerSheetState();
}

class _CurrencyPickerSheetState extends State<_CurrencyPickerSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final options = [
      (code: baseCode, name: baseName),
      for (final c in widget.table.currencies) (code: c.code, name: c.name),
    ].where((o) => matchesSearch(_search, o.code, o.name)).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SearchField(
                hint: 'Valyutani qidiring',
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            Expanded(
              child: options.isEmpty
                  ? const SingleChildScrollView(
                      child: EmptyView(
                        icon: Icons.search_off,
                        message: 'Hech narsa topilmadi',
                      ),
                    )
                  : ListView.builder(
                      itemCount: options.length,
                      itemBuilder: (context, i) {
                        final option = options[i];
                        final isSelected = option.code == widget.selected;
                        return ListTile(
                          selected: isSelected,
                          leading: FlagCircle(option.code),
                          title: Text(
                            option.code,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            option.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: isSelected ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.pop(context, option.code),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
