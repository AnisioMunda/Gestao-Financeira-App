import 'dart:math';

import 'package:gest_financ/data/models.dart';
import 'package:gest_financ/state/finance_store.dart';

/// Preenche o app com ~8 meses de dados fictícios mas realistas (em Kz),
/// usados apenas para as capturas de ecrã da loja.
Future<void> seedDemoData(FinanceStore store, {required DateTime now}) async {
  final rnd = Random(7);
  int kz(num v) => (v * 100).round();

  Future<FinanceGroup> group(String name, GroupKind kind, String icon, int color, {int? budget}) =>
      store.saveGroup(FinanceGroup(name: name, kind: kind, icon: icon, color: color, monthlyBudget: budget == null ? null : kz(budget)));
  Future<Category> cat(FinanceGroup g, String name, String icon) =>
      store.saveCategory(Category(groupId: g.id!, name: name, icon: icon, color: g.color));

  final rend = await group('Rendimentos', GroupKind.income, 'work', 0xFF43A047, budget: 600000);
  final capital = await group('Capital', GroupKind.capital, 'savings', 0xFF3949AB);
  final casa = await group('Casa', GroupKind.expense, 'home', 0xFF1E88E5, budget: 180000);
  final alim = await group('Alimentação', GroupKind.expense, 'food', 0xFFFB8C00, budget: 120000);
  final filha = await group('Despesas da Filha', GroupKind.expense, 'child', 0xFFD81B60, budget: 90000);
  final transp = await group('Transporte', GroupKind.expense, 'car', 0xFF546E7A, budget: 60000);
  final lazer = await group('Lazer', GroupKind.expense, 'leisure', 0xFF8E24AA);

  final salario = await cat(rend, 'Salário', 'work');
  final negocio = await cat(rend, 'Negócio', 'business');
  final banco = await cat(capital, 'Banco BAI', 'bank');
  final accoes = await cat(capital, 'Acções BODIVA', 'stocks');
  final poup = await cat(capital, 'Poupança', 'savings');
  final renda = await cat(casa, 'Renda', 'rent');
  final energia = await cat(casa, 'Energia', 'bolt');
  final agua = await cat(casa, 'Água', 'water');
  final net = await cat(casa, 'Internet e telefone', 'wifi');
  final super_ = await cat(alim, 'Supermercado', 'cart');
  final rest = await cat(alim, 'Restaurantes', 'food');
  final escola = await cat(filha, 'Escola', 'school');
  final saude = await cat(filha, 'Saúde', 'health');
  final roupa = await cat(filha, 'Roupa', 'clothes');
  final material = await cat(filha, 'Material escolar', 'book');
  final comb = await cat(transp, 'Combustível', 'fuel');
  final taxi = await cat(transp, 'Táxi', 'bus');
  final saidas = await cat(lazer, 'Saídas', 'leisure');
  final assin = await cat(lazer, 'Assinaturas', 'movie');

  Future<void> add(FinanceGroup g, Category? c, num v, DateTime d, {String note = '', Direction? dir}) => store.saveEntry(Entry(
        groupId: g.id!,
        categoryId: c?.id,
        amount: kz(v),
        direction: dir ?? g.kind.defaultDirection,
        date: d,
        note: note,
      ));

  num jitter(num base, double pct) => (base * (1 + (rnd.nextDouble() * 2 - 1) * pct) / 50).round() * 50;

  final start = DateTime(now.year, now.month - 7, 1);
  await add(capital, banco, 1200000, start, note: 'Saldo inicial');
  await add(capital, accoes, 650000, start, note: 'Carteira inicial');
  await add(capital, poup, 300000, start);

  for (var m = 7; m >= 0; m--) {
    final first = DateTime(now.year, now.month - m, 1);
    final lastDay = m == 0 ? now.day : DateTime(first.year, first.month + 1, 0).day;
    DateTime day(int d) => DateTime(first.year, first.month, d.clamp(1, lastDay), 9 + rnd.nextInt(10), rnd.nextInt(60));

    if (lastDay >= 25) await add(rend, salario, 485000, day(25), note: 'Salário');
    if (rnd.nextBool()) await add(rend, negocio, jitter(95000, 0.4), day(12), note: 'Venda de produtos');

    await add(casa, renda, 120000, day(2), note: 'Renda do apartamento');
    await add(casa, energia, jitter(18000, 0.3), day(8), note: 'ENDE');
    await add(casa, agua, jitter(7500, 0.2), day(9), note: 'EPAL');
    await add(casa, net, 15500, day(5), note: 'Internet + telemóvel');

    for (var w = 0; w < 4; w++) {
      await add(alim, super_, jitter(23000, 0.35), day(3 + w * 7), note: w == 0 ? 'Compras do mês' : '');
    }
    if (rnd.nextDouble() < 0.7) await add(alim, rest, jitter(14000, 0.5), day(15 + rnd.nextInt(10)));

    await add(filha, escola, 45000, day(5), note: 'Propina');
    if (rnd.nextDouble() < 0.4) await add(filha, saude, jitter(12000, 0.5), day(10 + rnd.nextInt(15)), note: 'Consulta pediatra');
    if (rnd.nextDouble() < 0.5) await add(filha, roupa, jitter(16000, 0.4), day(18));
    if (first.month == 9 || rnd.nextDouble() < 0.2) await add(filha, material, jitter(first.month == 9 ? 38000 : 6000, 0.2), day(3));

    for (var w = 0; w < 3; w++) {
      await add(transp, comb, jitter(12000, 0.25), day(4 + w * 9));
    }
    await add(transp, taxi, jitter(6000, 0.4), day(20));

    await add(lazer, assin, 4500, day(1), note: 'Streaming');
    if (rnd.nextDouble() < 0.6) await add(lazer, saidas, jitter(20000, 0.6), day(22), note: 'Fim de semana');

    if (lastDay >= 26) await add(capital, poup, 50000, day(26), note: 'Poupança mensal');
    await add(capital, accoes, jitter(14000, 0.9), day(28), note: 'Valorização', dir: rnd.nextDouble() < 0.8 ? Direction.inflow : Direction.outflow);
    if (m == 3) await add(capital, banco, 150000, day(14), note: 'Levantamento', dir: Direction.outflow);
  }

  // Gastos extra no mês actual, para gerar alertas interessantes.
  await add(casa, null, 42000, DateTime(now.year, now.month, (now.day - 3).clamp(1, 28)), note: 'Reparação da canalização');
  await add(filha, saude, 28000, DateTime(now.year, now.month, (now.day - 1).clamp(1, 28)), note: 'Farmácia');
}
