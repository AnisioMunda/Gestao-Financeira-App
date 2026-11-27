import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/period.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../state/finance_store.dart';
import '../groups/group_detail_screen.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

enum _Preset { thisMonth, lastMonth, last3, last6, year, all, custom }

extension on _Preset {
  String get label => switch (this) {
        _Preset.thisMonth => 'Este mês',
        _Preset.lastMonth => 'Mês anterior',
        _Preset.last3 => '3 meses',
        _Preset.last6 => '6 meses',
        _Preset.year => 'Este ano',
        _Preset.all => 'Tudo',
        _Preset.custom => 'Personalizado',
      };
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _Preset _preset = _Preset.thisMonth;
  DateTimeRange? _custom;

  /// Grupo escolhido para o detalhe por tipo (null = todos os de despesa).
  int? _drillGroupId;

  Period get _period {
    final now = DateTime.now();
    return switch (_preset) {
      _Preset.thisMonth => Period.month(now),
      _Preset.lastMonth => Period.month(DateTime(now.year, now.month - 1)),
      _Preset.last3 => Period.lastMonths(3, now),
      _Preset.last6 => Period.lastMonths(6, now),
      _Preset.year => Period.year(now),
      _Preset.all => Period.all(),
      _Preset.custom => Period(
          _custom!.start,
          DateTime(_custom!.end.year, _custom!.end.month, _custom!.end.day + 1),
          '${DateFormat('d MMM yy', 'pt_PT').format(_custom!.start)} – ${DateFormat('d MMM yy', 'pt_PT').format(_custom!.end)}',
        ),
    };
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _custom ?? DateTimeRange(start: DateTime(now.year, now.month), end: now),
    );
    if (r != null) {
      setState(() {
        _custom = r;
        _preset = _Preset.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final money = store.money;
    final stats = store.stats;
    final p = _period;
    final t = Theme.of(context);

    final inc = stats.income(p);
    final exp = stats.expense(p);
    final byGroup = stats.byGroup(p, GroupKind.expense);
    final incomeByGroup = stats.byGroup(p, GroupKind.income);
    final drillGroup = store.groupById(_drillGroupId);
    final byCat = drillGroup == null
        ? stats.byCategory(p)
        : stats.byCategory(p, groupId: drillGroup.id);

    // Evolução: últimos 6 meses até ao fim do período (ou até hoje).
    final ref = p.end.isAfter(DateTime.now()) ? DateTime.now() : p.end.subtract(const Duration(days: 1));
    final monthly = stats.monthly(6, ref);

    final hasCapital = store.groups.any((g) => g.kind == GroupKind.capital);
    final capitalSources = stats.capitalBySource(until: p.end.isAfter(DateTime.now()) ? null : p.end);
    final capitalPoints = [
      for (var i = 11; i >= 0; i--)
        () {
          final m = DateTime(ref.year, ref.month - i);
          return (m, stats.capitalTotal(until: DateTime(m.year, m.month + 1)));
        }(),
    ];
    // Começa no primeiro mês com capital, para não mostrar meses vazios.
    while (capitalPoints.length > 2 && capitalPoints.first.$2 == 0) {
      capitalPoints.removeAt(0);
    }

    final expenseGroups = store.groups.where((g) => g.kind == GroupKind.expense).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Estatísticas')),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
            for (final pr in _Preset.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(pr == _Preset.custom && _custom != null ? p.label : pr.label),
                  selected: _preset == pr,
                  onSelected: (_) => pr == _Preset.custom ? _pickCustom() : setState(() => _preset = pr),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(p.label, style: t.textTheme.bodySmall),
        ),
        _KpiRow(income: inc, expense: exp),
        const SectionTitle('Conclusões'),
        ...stats.insights(p, money).map((i) => _InsightTile(insight: i)),
        const SectionTitle('Onde gasta mais (por grupo)'),
        if (byGroup.isEmpty)
          const _NoData()
        else
          RankedBars(
            money: money,
            items: [
              for (final e in byGroup)
                RankedItem(
                  label: e.key.name,
                  value: e.value,
                  icon: e.key.icon,
                  color: e.key.color,
                  onTap: () => setState(() => _drillGroupId = e.key.id),
                ),
            ],
          ),
        SectionTitle(
          'Por tipo de despesa',
          trailing: expenseGroups.isEmpty
              ? null
              : DropdownButton<int?>(
                  value: _drillGroupId != null && expenseGroups.any((g) => g.id == _drillGroupId) ? _drillGroupId : null,
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos os grupos')),
                    for (final g in expenseGroups) DropdownMenuItem(value: g.id, child: Text(g.name)),
                  ],
                  onChanged: (v) => setState(() => _drillGroupId = v),
                ),
        ),
        if (byCat.isEmpty)
          const _NoData()
        else
          RankedBars(
            money: money,
            items: [
              for (final e in byCat)
                RankedItem(
                  label: e.key == null
                      ? 'Sem tipo'
                      : drillGroup == null
                          ? '${e.key!.name} · ${store.groupById(e.key!.groupId)?.name ?? ''}'
                          : e.key!.name,
                  value: e.value,
                  icon: e.key?.icon ?? 'other',
                  color: e.key?.color ?? 0xFF9E9E9E,
                ),
            ],
          ),
        const SectionTitle('Evolução mensal'),
        Padding(padding: const EdgeInsets.fromLTRB(8, 0, 16, 0), child: MonthlyBarsChart(months: monthly, money: money)),
        _MonthlyTable(months: monthly),
        if (incomeByGroup.isNotEmpty) ...[
          const SectionTitle('Receitas por grupo'),
          RankedBars(
            money: money,
            items: [
              for (final e in incomeByGroup)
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
        ],
        if (hasCapital) ...[
          SectionTitle('Capital por fonte', trailing: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(money.format(capitalSources.fold(0, (s, e) => s + e.value)),
                style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          )),
          if (capitalSources.isEmpty)
            const _NoData()
          else
            RankedBars(
              money: money,
              items: [
                for (final e in capitalSources)
                  RankedItem(
                    label: e.key == null
                        ? 'Sem fonte'
                        : '${e.key!.name} · ${store.groupById(e.key!.groupId)?.name ?? ''}',
                    value: e.value,
                    icon: e.key?.icon ?? 'other',
                    color: e.key?.color ?? 0xFF9E9E9E,
                  ),
              ],
            ),
          const SectionTitle('Evolução do património'),
          Padding(padding: const EdgeInsets.fromLTRB(8, 0, 16, 0), child: CapitalLineChart(points: capitalPoints, money: money)),
        ],
      ]),
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.income, required this.expense});
  final int income;
  final int expense;

  @override
  Widget build(BuildContext context) {
    final money = context.read<FinanceStore>().money;
    final bal = income - expense;
    Widget tile(String label, int v, Color? color) => Expanded(
          child: Card(
            margin: const EdgeInsets.all(4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                FittedBox(
                  child: Text(money.format(v),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color)),
                ),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        tile('Receitas', income, null),
        tile('Despesas', expense, null),
        tile('Saldo', bal, amountColor(context, bal)),
      ]),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.insight});
  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (insight.tone) {
      InsightTone.good => (Icons.check_circle_outline, const Color(0xFF0AAC23)),
      InsightTone.warning => (Icons.warning_amber_rounded, const Color(0xFFF18A59)),
      InsightTone.info => (Icons.lightbulb_outline, Theme.of(context).colorScheme.primary),
    };
    return ListTile(
      dense: true,
      leading: Icon(icon, color: color),
      title: Text(insight.title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: insight.detail.isEmpty ? null : Text(insight.detail),
    );
  }
}

/// Vista em tabela dos mesmos números do gráfico mensal (acessibilidade).
class _MonthlyTable extends StatelessWidget {
  const _MonthlyTable({required this.months});
  final List<MonthTotals> months;

  @override
  Widget build(BuildContext context) {
    final money = context.read<FinanceStore>().money;
    final style = Theme.of(context).textTheme.bodySmall;
    return ExpansionTile(
      title: Text('Ver em tabela', style: Theme.of(context).textTheme.bodyMedium),
      children: [
        Table(
          columnWidths: const {0: FlexColumnWidth(1.2)},
          children: [
            TableRow(children: [
              for (final h in ['Mês', 'Receitas', 'Despesas', 'Saldo'])
                Padding(padding: const EdgeInsets.all(6), child: Text(h, style: style?.copyWith(fontWeight: FontWeight.bold))),
            ]),
            for (final m in months.reversed)
              TableRow(children: [
                Padding(padding: const EdgeInsets.all(6), child: Text(DateFormat.yMMM('pt_PT').format(m.month), style: style)),
                Padding(padding: const EdgeInsets.all(6), child: Text(money.format(m.income), style: style)),
                Padding(padding: const EdgeInsets.all(6), child: Text(money.format(m.expense), style: style)),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(money.format(m.balance), style: style?.copyWith(color: amountColor(context, m.balance))),
                ),
              ]),
          ],
        ),
      ],
    );
  }
}

class _NoData extends StatelessWidget {
  const _NoData();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text('Sem dados neste período.', style: Theme.of(context).textTheme.bodySmall),
      );
}
