import '../core/money.dart';
import '../core/period.dart';
import 'models.dart';

enum InsightTone { good, warning, info }

class Insight {
  const Insight(this.tone, this.title, this.detail);
  final InsightTone tone;
  final String title;
  final String detail;
}

class MonthTotals {
  const MonthTotals(this.month, this.income, this.expense);
  final DateTime month;
  final int income;
  final int expense;
  int get balance => income - expense;
}

class BudgetStatus {
  const BudgetStatus(this.group, this.spent, this.budget);
  final FinanceGroup group;
  final int spent;
  final int budget;
  double get ratio => budget <= 0 ? 0 : spent / budget;
  bool get exceeded => group.kind == GroupKind.expense && spent > budget;
}

/// Cálculos estatísticos sobre os registos. Não depende de Flutter.
///
/// Regras:
/// * Grupos de **Despesa** e **Receita** formam o fluxo de caixa.
/// * Grupos de **Capital** são património: mostram saldo acumulado por fonte e
///   não entram nos totais de receitas/despesas.
class Stats {
  Stats({required List<FinanceGroup> groups, required this.categories, required this.entries})
      : groupsById = {for (final g in groups) g.id!: g};

  final Map<int, FinanceGroup> groupsById;
  final List<Category> categories;
  final List<Entry> entries;

  late final Map<int, Category> categoriesById = {for (final c in categories) c.id!: c};

  GroupKind? kindOf(Entry e) => groupsById[e.groupId]?.kind;

  Iterable<Entry> inPeriod(Period p) => entries.where((e) => p.contains(e.date));

  Iterable<Entry> _cash(Period p) => inPeriod(p).where((e) {
        final k = kindOf(e);
        return k == GroupKind.expense || k == GroupKind.income;
      });

  /// Valor líquido de despesa de um registo (reembolsos subtraem).
  int _expenseValue(Entry e) => -e.signedAmount;

  int income(Period p) => _cash(p).where((e) => kindOf(e) == GroupKind.income).fold(0, (s, e) => s + e.signedAmount);

  int expense(Period p) =>
      _cash(p).where((e) => kindOf(e) == GroupKind.expense).fold(0, (s, e) => s + _expenseValue(e));

  int balance(Period p) => income(p) - expense(p);

  /// Totais por grupo para um dado tipo de grupo, ordenados do maior para o menor.
  List<MapEntry<FinanceGroup, int>> byGroup(Period p, GroupKind kind) {
    final totals = <int, int>{};
    for (final e in inPeriod(p)) {
      if (kindOf(e) != kind) continue;
      final v = kind == GroupKind.expense ? _expenseValue(e) : e.signedAmount;
      totals[e.groupId] = (totals[e.groupId] ?? 0) + v;
    }
    final list = [
      for (final t in totals.entries)
        if (t.value != 0) MapEntry(groupsById[t.key]!, t.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Totais por tipo (categoria) dentro de um grupo, ou de todos os grupos de
  /// [kind] quando [groupId] é nulo. A chave nula representa "Sem tipo".
  List<MapEntry<Category?, int>> byCategory(Period p, {int? groupId, GroupKind kind = GroupKind.expense}) {
    final totals = <int?, int>{};
    for (final e in inPeriod(p)) {
      if (groupId != null ? e.groupId != groupId : kindOf(e) != kind) continue;
      final k = groupsById[e.groupId]!.kind;
      final v = k == GroupKind.expense ? _expenseValue(e) : e.signedAmount;
      totals[e.categoryId] = (totals[e.categoryId] ?? 0) + v;
    }
    final list = [
      for (final t in totals.entries)
        if (t.value != 0) MapEntry(t.key == null ? null : categoriesById[t.key], t.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Receitas e despesas dos últimos [months] meses até [ref] (inclusive).
  List<MonthTotals> monthly(int months, DateTime ref) => [
        for (var i = months - 1; i >= 0; i--)
          () {
            final m = Period.month(DateTime(ref.year, ref.month - i));
            return MonthTotals(m.start, income(m), expense(m));
          }(),
      ];

  // ---------------------------------------------------------------- Capital

  /// Saldo acumulado de capital por fonte, até [until] (exclusivo).
  List<MapEntry<Category?, int>> capitalBySource({DateTime? until, int? groupId}) {
    final totals = <int?, int>{};
    for (final e in entries) {
      if (kindOf(e) != GroupKind.capital) continue;
      if (groupId != null && e.groupId != groupId) continue;
      if (until != null && !e.date.isBefore(until)) continue;
      totals[e.categoryId] = (totals[e.categoryId] ?? 0) + e.signedAmount;
    }
    return [
      for (final t in totals.entries)
        if (t.value != 0) MapEntry(t.key == null ? null : categoriesById[t.key], t.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
  }

  int capitalTotal({DateTime? until}) => capitalBySource(until: until).fold(0, (s, e) => s + e.value);

  // ---------------------------------------------------------------- Budgets

  List<BudgetStatus> budgets(Period month) {
    final list = <BudgetStatus>[];
    for (final g in groupsById.values) {
      final b = g.monthlyBudget;
      if (b == null || b <= 0 || g.archived) continue;
      var total = 0;
      for (final e in inPeriod(month)) {
        if (e.groupId != g.id) continue;
        total += g.kind == GroupKind.expense ? _expenseValue(e) : e.signedAmount;
      }
      list.add(BudgetStatus(g, total, b));
    }
    list.sort((a, b) => b.ratio.compareTo(a.ratio));
    return list;
  }

  // --------------------------------------------------------------- Insights

  /// Conclusões automáticas para apoiar a tomada de decisão.
  List<Insight> insights(Period p, Money money) {
    final out = <Insight>[];
    final exp = expense(p);
    final inc = income(p);

    if (exp == 0 && inc == 0) {
      return const [Insight(InsightTone.info, 'Sem movimentos', 'Ainda não há registos neste período.')];
    }

    final groups = byGroup(p, GroupKind.expense);
    if (groups.isNotEmpty && exp > 0) {
      final top = groups.first;
      final pct = (top.value * 100 / exp).round();
      out.add(Insight(InsightTone.info, 'Maior fonte de gastos: ${top.key.name}',
          '${money.format(top.value)} — $pct% de todas as despesas do período.'));
    }

    final cats = byCategory(p);
    if (cats.isNotEmpty && exp > 0) {
      final top = cats.first;
      final name = top.key?.name ?? 'Sem tipo';
      final groupName = top.key == null ? '' : ' (${groupsById[top.key!.groupId]?.name})';
      out.add(Insight(InsightTone.info, 'Tipo de despesa mais pesado: $name$groupName',
          '${money.format(top.value)} — ${(top.value * 100 / exp).round()}% das despesas.'));
    }

    final prev = p.previous();
    final prevExp = expense(prev);
    if (prevExp > 0 && exp > 0) {
      final change = ((exp - prevExp) * 100 / prevExp).round();
      if (change.abs() >= 5) {
        out.add(Insight(
          change > 0 ? InsightTone.warning : InsightTone.good,
          change > 0 ? 'Despesas subiram $change%' : 'Despesas desceram ${change.abs()}%',
          'Face ao período anterior (${money.format(prevExp)} → ${money.format(exp)}).',
        ));
      } else {
        out.add(const Insight(InsightTone.info, 'Despesas estáveis', 'Variação inferior a 5% face ao período anterior.'));
      }
      // Grupo que mais cresceu.
      final prevByGroup = {for (final g in byGroup(prev, GroupKind.expense)) g.key.id: g.value};
      MapEntry<FinanceGroup, int>? worst;
      for (final g in groups) {
        final delta = g.value - (prevByGroup[g.key.id] ?? 0);
        if (delta > 0 && (worst == null || delta > worst.value)) worst = MapEntry(g.key, delta);
      }
      if (worst != null && worst.value * 10 >= prevExp) {
        out.add(Insight(InsightTone.warning, '${worst.key.name} foi o que mais aumentou',
            'Mais ${money.format(worst.value)} do que no período anterior.'));
      }
    }

    if (inc > 0) {
      final rate = ((inc - exp) * 100 / inc).round();
      if (rate >= 20) {
        out.add(Insight(InsightTone.good, 'Está a poupar $rate% das receitas',
            'Sobram ${money.format(inc - exp)} depois das despesas.'));
      } else if (rate >= 0) {
        out.add(Insight(InsightTone.warning, 'Taxa de poupança de $rate%',
            'Sobram ${money.format(inc - exp)}. Uma meta comum é poupar pelo menos 20%.'));
      } else {
        out.add(Insight(InsightTone.warning, 'Gastou mais do que recebeu',
            'As despesas excedem as receitas em ${money.format(exp - inc)}.'));
      }
    }

    if (exp > 0) {
      out.add(Insight(InsightTone.info, 'Média diária de gastos', '${money.format(exp ~/ p.days)} por dia.'));
      Entry? biggest;
      for (final e in _cash(p)) {
        if (kindOf(e) == GroupKind.expense && e.direction == Direction.outflow) {
          if (biggest == null || e.amount > biggest.amount) biggest = e;
        }
      }
      if (biggest != null) {
        final c = biggest.categoryId == null ? null : categoriesById[biggest.categoryId];
        final what = [groupsById[biggest.groupId]?.name, c?.name, if (biggest.note.isNotEmpty) biggest.note]
            .whereType<String>()
            .join(' · ');
        out.add(Insight(InsightTone.info, 'Maior despesa única: ${money.format(biggest.amount)}', what));
      }
    }

    // Orçamentos (apenas quando o período é um único mês).
    final months = (p.end.year - p.start.year) * 12 + p.end.month - p.start.month;
    if (months == 1 && p.start.day == 1) {
      for (final b in budgets(p)) {
        if (b.exceeded) {
          out.add(Insight(InsightTone.warning, 'Orçamento ultrapassado: ${b.group.name}',
              '${money.format(b.spent)} de ${money.format(b.budget)} (+${money.format(b.spent - b.budget)}).'));
        } else if (b.group.kind == GroupKind.expense && b.ratio >= 0.8) {
          out.add(Insight(InsightTone.warning, '${b.group.name} perto do limite',
              '${(b.ratio * 100).round()}% do orçamento mensal já usado.'));
        }
      }
    }
    return out;
  }
}
