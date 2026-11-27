import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/period.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../entries/entry_form.dart';
import '../widgets/common.dart';
import '../widgets/entry_tile.dart';
import 'category_form.dart';
import 'group_form.dart';

/// Detalhe de um grupo: resumo, gestão dos tipos/fontes e últimos registos.
class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.groupId});
  final int groupId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final g = store.groupById(groupId);
    if (g == null) return const Scaffold(body: SizedBox.shrink()); // apagado
    final money = store.money;
    final stats = store.stats;
    final month = Period.month(DateTime.now());
    final cats = store.categoriesOf(g.id!, includeArchived: true);
    final recent = store.entries.where((e) => e.groupId == g.id).take(10).toList();

    final int headline;
    final String headlineLabel;
    final Map<int?, int> perCategory;
    if (g.kind == GroupKind.capital) {
      final bySource = stats.capitalBySource(groupId: g.id);
      headline = bySource.fold(0, (s, e) => s + e.value);
      headlineLabel = 'Saldo actual';
      perCategory = {for (final e in bySource) e.key?.id: e.value};
    } else {
      final byCat = stats.byCategory(month, groupId: g.id);
      headline = byCat.fold(0, (s, e) => s + e.value);
      headlineLabel = g.kind == GroupKind.expense ? 'Gasto este mês' : 'Recebido este mês';
      perCategory = {for (final e in byCat) e.key?.id: e.value};
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(g.name),
        actions: [
          IconButton(
            tooltip: 'Editar grupo',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupFormScreen(group: g))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'archive') {
                await store.saveGroup(g.copyWith(archived: !g.archived));
              } else if (v == 'delete') {
                final n = store.entryCountOf(g.id!);
                final ok = await confirm(
                  context,
                  title: 'Apagar "${g.name}"?',
                  message: n == 0
                      ? 'O grupo e os seus tipos serão apagados.'
                      : 'Serão também apagados $n registo(s) deste grupo. Se quer apenas escondê-lo, use "Arquivar".',
                );
                if (ok && context.mounted) {
                  Navigator.pop(context);
                  await store.deleteGroup(g.id!);
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'archive', child: Text(g.archived ? 'Desarquivar' : 'Arquivar')),
              const PopupMenuItem(value: 'delete', child: Text('Apagar grupo')),
            ],
          ),
        ],
      ),
      floatingActionButton: g.archived
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab-group-$groupId',
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => EntryFormScreen(initialGroupId: g.id))),
              icon: const Icon(Icons.add),
              label: const Text('Registar'),
            ),
      body: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            ColorIcon(icon: g.icon, color: g.color, size: 56),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${g.kind.label} · $headlineLabel', style: Theme.of(context).textTheme.bodySmall),
                Text(money.format(headline), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                if (g.monthlyBudget != null && g.kind != GroupKind.capital) ...[
                  const SizedBox(height: 6),
                  _BudgetBar(spent: headline, budget: g.monthlyBudget!, kind: g.kind),
                ],
              ]),
            ),
          ]),
        ),
        SectionTitle(
          g.kind.categoriesLabel,
          trailing: TextButton.icon(
            onPressed: () => showCategoryForm(context, g),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
        ),
        if (cats.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              g.kind == GroupKind.capital
                  ? 'Adicione as fontes do seu capital, ex.: Banco BAI, Acções, Poupança.'
                  : 'Adicione tipos para detalhar este grupo, ex.: Escola, Saúde, Roupa.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        for (final c in cats)
          ListTile(
            leading: ColorIcon(icon: c.icon, color: c.color, size: 36),
            title: Text(c.name, style: c.archived ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
            subtitle: Text(c.archived ? 'Arquivado' : money.format(perCategory[c.id] ?? 0)),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                switch (v) {
                  case 'edit':
                    await showCategoryForm(context, g, category: c);
                  case 'archive':
                    await store.saveCategory(c.copyWith(archived: !c.archived));
                  case 'delete':
                    final ok = await confirm(context,
                        title: 'Apagar "${c.name}"?',
                        message: 'Os registos deste tipo não são apagados; ficam "sem tipo".');
                    if (ok) await store.deleteCategory(c.id!);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(value: 'archive', child: Text(c.archived ? 'Reactivar' : 'Arquivar')),
                const PopupMenuItem(value: 'delete', child: Text('Apagar')),
              ],
            ),
            onTap: () => showCategoryForm(context, g, category: c),
          ),
        if (recent.isNotEmpty) ...[
          const SectionTitle('Últimos registos'),
          for (final e in recent) EntryTile(entry: e, showDate: true),
        ],
      ]),
    );
  }
}

class _BudgetBar extends StatelessWidget {
  const _BudgetBar({required this.spent, required this.budget, required this.kind});
  final int spent;
  final int budget;
  final GroupKind kind;

  @override
  Widget build(BuildContext context) {
    final money = context.read<FinanceStore>().money;
    final ratio = budget == 0 ? 0.0 : spent / budget;
    final over = kind == GroupKind.expense && ratio > 1;
    final warn = kind == GroupKind.expense && ratio >= 0.8;
    final color = over ? Colors.red : (warn ? Colors.orange : Theme.of(context).colorScheme.primary);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: ratio.clamp(0, 1), minHeight: 8, color: color),
      ),
      const SizedBox(height: 4),
      Text(
        '${(ratio * 100).round()}% de ${money.format(budget)} ${kind == GroupKind.expense ? '(limite)' : '(meta)'}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: over ? Colors.red : null),
      ),
    ]);
  }
}
