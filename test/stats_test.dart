import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/core/money.dart';
import 'package:gest_financ/core/period.dart';
import 'package:gest_financ/data/models.dart';
import 'package:gest_financ/data/stats.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  const casa = FinanceGroup(id: 1, name: 'Casa', kind: GroupKind.expense, icon: 'home', color: 0, monthlyBudget: 50000);
  const filha = FinanceGroup(id: 2, name: 'Filha', kind: GroupKind.expense, icon: 'child', color: 0);
  const salario = FinanceGroup(id: 3, name: 'Salário', kind: GroupKind.income, icon: 'work', color: 0);
  const capital = FinanceGroup(id: 4, name: 'Capital', kind: GroupKind.capital, icon: 'savings', color: 0);

  const escola = Category(id: 10, groupId: 2, name: 'Escola', icon: 'school', color: 0);
  const saude = Category(id: 11, groupId: 2, name: 'Saúde', icon: 'health', color: 0);
  const banco = Category(id: 20, groupId: 4, name: 'Banco', icon: 'bank', color: 0);
  const accoes = Category(id: 21, groupId: 4, name: 'Acções', icon: 'stocks', color: 0);

  Entry e(int g, int amount, Direction d, DateTime date, {int? cat}) =>
      Entry(groupId: g, categoryId: cat, amount: amount, direction: d, date: date);

  final nov = DateTime(2026, 11, 10);
  final oct = DateTime(2026, 10, 10);

  final stats = Stats(
    groups: [casa, filha, salario, capital],
    categories: [escola, saude, banco, accoes],
    entries: [
      e(3, 300000, Direction.inflow, nov), // salário 3000
      e(1, 60000, Direction.outflow, nov), // casa 600 (orçamento 500)
      e(1, 5000, Direction.inflow, nov), // reembolso casa 50
      e(2, 40000, Direction.outflow, nov, cat: 10), // escola 400
      e(2, 10000, Direction.outflow, nov, cat: 11), // saúde 100
      e(1, 30000, Direction.outflow, oct), // casa out 300
      e(3, 300000, Direction.inflow, oct),
      e(4, 1000000, Direction.inflow, oct, cat: 20), // banco 10000
      e(4, 200000, Direction.outflow, nov, cat: 20), // levantamento 2000
      e(4, 500000, Direction.inflow, nov, cat: 21), // acções 5000
    ],
  );

  late final p = Period.month(nov);
  final money = Money(const AppSettings());

  test('receitas e despesas ignoram o capital e descontam reembolsos', () {
    expect(stats.income(p), 300000);
    expect(stats.expense(p), 60000 - 5000 + 40000 + 10000);
    expect(stats.balance(p), 300000 - 105000);
  });

  test('despesas por grupo ordenadas do maior para o menor', () {
    final g = stats.byGroup(p, GroupKind.expense);
    expect(g.map((x) => x.key.name), ['Casa', 'Filha']);
    expect(g.first.value, 55000);
  });

  test('detalhe por tipo dentro de um grupo', () {
    final c = stats.byCategory(p, groupId: 2);
    expect(c.map((x) => x.key?.name), ['Escola', 'Saúde']);
    expect(c.first.value, 40000);
  });

  test('capital acumulado por fonte', () {
    final s = stats.capitalBySource();
    expect({for (final x in s) x.key!.name: x.value}, {'Banco': 800000, 'Acções': 500000});
    expect(stats.capitalTotal(until: DateTime(2026, 11)), 1000000);
  });

  test('orçamento ultrapassado é detectado', () {
    final b = stats.budgets(p).single;
    expect(b.group.name, 'Casa');
    expect(b.spent, 55000);
    expect(b.exceeded, isTrue);
  });

  test('evolução mensal', () {
    final m = stats.monthly(2, nov);
    expect(m.map((x) => x.month.month), [10, 11]);
    expect(m.first.expense, 30000);
    expect(m.last.income, 300000);
  });

  test('conclusões incluem maior gasto, subida e orçamento', () {
    final titles = stats.insights(p, money).map((i) => i.title).toList();
    expect(titles, contains('Maior fonte de gastos: Casa'));
    expect(titles.any((t) => t.startsWith('Despesas subiram')), isTrue);
    expect(titles, contains('Orçamento ultrapassado: Casa'));
    expect(titles.any((t) => t.startsWith('Está a poupar')), isTrue);
  });

  test('período anterior de um mês é o mês anterior', () {
    final prev = Period.month(DateTime(2026, 1, 5)).previous();
    expect(prev.start, DateTime(2025, 12));
    expect(prev.end, DateTime(2026, 1));
  });
}
