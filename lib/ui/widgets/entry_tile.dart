import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../entries/entry_form.dart';
import 'common.dart';

class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, this.showDate = false});

  final Entry entry;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final g = store.groupById(entry.groupId);
    final c = store.categoryById(entry.categoryId);
    final subtitle = [
      if (c != null) g?.name,
      if (entry.note.isNotEmpty) entry.note,
      if (showDate) DateFormat('d MMM yyyy', 'pt_PT').format(entry.date),
    ].whereType<String>().join(' · ');
    return ListTile(
      leading: ColorIcon(icon: c?.icon ?? g?.icon ?? 'other', color: c?.color ?? g?.color ?? 0xFF9E9E9E),
      title: Text(c?.name ?? g?.name ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        store.money.format(entry.signedAmount, signed: true),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: amountColor(context, entry.signedAmount),
              fontWeight: FontWeight.w600,
            ),
      ),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EntryFormScreen(entry: entry))),
    );
  }
}

/// Barra "< Novembro de 2026 >" para navegar entre meses.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({super.key, required this.month, required this.onChanged});

  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat.yMMMM('pt_PT').format(month);
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(
        onPressed: () => onChanged(DateTime(month.year, month.month - 1)),
        icon: const Icon(Icons.chevron_left),
        tooltip: 'Mês anterior',
      ),
      TextButton(
        onPressed: isCurrent ? null : () => onChanged(DateTime(now.year, now.month)),
        child: Text(label[0].toUpperCase() + label.substring(1), style: Theme.of(context).textTheme.titleMedium),
      ),
      IconButton(
        onPressed: () => onChanged(DateTime(month.year, month.month + 1)),
        icon: const Icon(Icons.chevron_right),
        tooltip: 'Mês seguinte',
      ),
    ]);
  }
}
