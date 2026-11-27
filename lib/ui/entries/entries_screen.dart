import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/period.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';
import '../widgets/entry_tile.dart';

/// Lista de todos os registos, com filtros por mês, grupo e texto.
class EntriesScreen extends StatefulWidget {
  const EntriesScreen({super.key});

  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _allTime = false;
  int? _groupId;
  String _query = '';
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final money = store.money;
    final period = _allTime ? Period.all() : Period.month(_month);
    final q = _query.toLowerCase();

    final list = store.entries.where((e) {
      if (!period.contains(e.date)) return false;
      if (_groupId != null && e.groupId != _groupId) return false;
      if (q.isEmpty) return true;
      final c = store.categoryById(e.categoryId)?.name ?? '';
      final g = store.groupById(e.groupId)?.name ?? '';
      return e.note.toLowerCase().contains(q) || c.toLowerCase().contains(q) || g.toLowerCase().contains(q);
    }).toList();

    // Agrupar por dia.
    final days = <DateTime, List<Entry>>{};
    for (final e in list) {
      days.putIfAbsent(DateTime(e.date.year, e.date.month, e.date.day), () => []).add(e);
    }

    final total = list.fold<int>(0, (s, e) => s + e.signedAmount);

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Pesquisar descrição, tipo, grupo…', border: InputBorder.none),
                onChanged: (v) => setState(() => _query = v),
              )
            : const Text('Registos'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
        ],
      ),
      body: Column(children: [
        if (!_allTime) MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            FilterChip(
              label: const Text('Todo o histórico'),
              selected: _allTime,
              onSelected: (v) => setState(() => _allTime = v),
            ),
            const SizedBox(width: 8),
            for (final g in store.activeGroups) ...[
              FilterChip(
                avatar: ColorIcon(icon: g.icon, color: g.color, size: 22),
                label: Text(g.name),
                selected: _groupId == g.id,
                onSelected: (v) => setState(() => _groupId = v ? g.id : null),
              ),
              const SizedBox(width: 8),
            ],
          ]),
        ),
        if (list.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(children: [
              Text('${list.length} registo(s)', style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              Text('Total: ${money.format(total, signed: true)}',
                  style: TextStyle(color: amountColor(context, total), fontWeight: FontWeight.w600)),
            ]),
          ),
        Expanded(
          child: list.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Sem registos',
                  message: 'Toque em "Registar" para adicionar um movimento.',
                )
              : ListView(padding: const EdgeInsets.only(bottom: 88), children: [
                  for (final day in days.entries) ...[
                    _DayHeader(day: day.key, total: day.value.fold(0, (s, e) => s + e.signedAmount)),
                    for (final e in day.value) _Dismissible(entry: e),
                  ],
                ]),
        ),
      ]),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.total});
  final DateTime day;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final money = context.read<FinanceStore>().money;
    return Container(
      color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(children: [
        Text(DateFormat("EEEE, d 'de' MMMM", 'pt_PT').format(day), style: t.textTheme.labelLarge),
        const Spacer(),
        Text(money.format(total, signed: true), style: t.textTheme.labelLarge?.copyWith(color: amountColor(context, total))),
      ]),
    );
  }
}

class _Dismissible extends StatelessWidget {
  const _Dismissible({required this.entry});
  final Entry entry;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('entry-${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      onDismissed: (_) async {
        final store = context.read<FinanceStore>();
        final messenger = ScaffoldMessenger.of(context);
        await store.deleteEntry(entry.id!);
        messenger.showSnackBar(SnackBar(
          content: const Text('Registo apagado'),
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () => store.saveEntry(Entry(
              groupId: entry.groupId,
              categoryId: entry.categoryId,
              amount: entry.amount,
              direction: entry.direction,
              date: entry.date,
              note: entry.note,
            )),
          ),
        ));
      },
      child: EntryTile(entry: entry),
    );
  }
}
