import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/period.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../state/finance_store.dart';
import '../groups/group_detail_screen.dart';
import '../settings/settings_screen.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/entry_tile.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onSeeAllEntries, required this.onSeeStats});

  final VoidCallback onSeeAllEntries;
  final VoidCallback onSeeStats;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final money = store.money;
    final stats = store.stats;
    final p = Period.month(_month);
    final t = Theme.of(context);

    final inc = stats.income(p);
    final exp = stats.expense(p);
    final bal = inc - exp;
    final hasCapital = store.groups.any((g) => g.kind == GroupKind.capital);
    final capital = stats.capitalTotal(until: p.end);
    final budgets = stats.budgets(p);
    final byGroup = stats.byGroup(p, GroupKind.expense);
    final recent = store.entries.where((e) => p.contains(e.date)).take(5).toList();
    final warnings = stats.insights(p, money).where((i) => i.tone != InsightTone.info).take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestão Financeira'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
        MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: t.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Saldo do mês', style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onPrimaryContainer)),
              FittedBox(
                child: Text(money.format(bal),
                    style: t.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: t.colorScheme.onPrimaryContainer)),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _MiniStat(icon: Icons.south_west, label: 'Receitas', value: money.format(inc))),
                Expanded(child: _MiniStat(icon: Icons.north_east, label: 'Despesas', value: money.format(exp))),
              ]),
              if (hasCapital) ...[
                const Divider(height: 24),
                _MiniStat(icon: Icons.savings_outlined, label: 'Património total (capital)', value: money.format(capital)),
              ],
            ]),
          ),
        ),
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final w in warnings)
            ListTile(
              dense: true,
              leading: Icon(w.tone == InsightTone.good ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  color: w.tone == InsightTone.good ? const Color(0xFF0AAC23) : const Color(0xFFF18A59)),
              title: Text(w.title),
              subtitle: Text(w.detail),
              onTap: widget.onSeeStats,
            ),
        ],
        if (budgets.isNotEmpty) ...[
          const SectionTitle('Orçamentos do mês'),
          for (final b in budgets) _BudgetRow(status: b),
        ],
        SectionTitle('Gastos por grupo',
            trailing: TextButton(onPressed: widget.onSeeStats, child: const Text('Estatísticas'))),
        if (byGroup.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Ainda sem despesas neste mês.', style: t.textTheme.bodySmall),
          )
        else
          RankedBars(
            money: money,
            maxItems: 5,
            items: [
              for (final e in byGroup)
                RankedItem(
                  label: e.key.name,
                  value: e.value,
                  icon: e.key.icon,
                  color: e.key.color,
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => GroupDetailScreen(groupId: e.key.id!))),
                ),
            ],
          ),
        SectionTitle('Últimos registos',
            trailing: TextButton(onPressed: widget.onSeeAllEntries, child: const Text('Ver todos'))),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Toque em "Registar" para adicionar o primeiro movimento.', style: t.textTheme.bodySmall),
          ),
        for (final e in recent) EntryTile(entry: e, showDate: true),
      ]),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme.onPrimaryContainer;
    return Row(children: [
      Icon(icon, size: 18, color: c),
      const SizedBox(width: 6),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: t.textTheme.bodySmall?.copyWith(color: c)),
          Text(value, style: t.textTheme.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w600)),
        ]),
      ),
    ]);
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.status});
  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final money = context.read<FinanceStore>().money;
    final g = status.group;
    final expense = g.kind == GroupKind.expense;
    final color = status.exceeded
        ? const Color(0xFFDC3C3D)
        : expense && status.ratio >= 0.8
            ? const Color(0xFFF18A59)
            : Theme.of(context).colorScheme.primary;
    final remaining = status.budget - status.spent;
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupDetailScreen(groupId: g.id!))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(children: [
          ColorIcon(icon: g.icon, color: g.color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(g.name)),
                Text('${money.format(status.spent)} / ${money.format(status.budget)}',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: status.ratio.clamp(0, 1), minHeight: 8, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                expense
                    ? (status.exceeded
                        ? '⚠ Ultrapassado em ${money.format(-remaining)}'
                        : 'Disponível: ${money.format(remaining)}')
                    : (remaining <= 0 ? '✓ Meta atingida' : 'Falta ${money.format(remaining)} para a meta'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
