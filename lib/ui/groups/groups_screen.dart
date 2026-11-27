import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/period.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';
import 'group_detail_screen.dart';
import 'group_form.dart';

/// Lista dos grupos de gestão criados pelo utilizador.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final month = Period.month(DateTime.now());
    final stats = store.stats;
    final archived = store.groups.where((g) => g.archived).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Os meus grupos')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-groups',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupFormScreen())),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Novo grupo'),
      ),
      body: store.groups.isEmpty
          ? const EmptyState(
              icon: Icons.folder_open,
              title: 'Ainda não tem grupos',
              message: 'Crie grupos à sua medida: "Capital", "Despesas da Filha", "Casa", "Negócio"…',
            )
          : ListView(padding: const EdgeInsets.only(bottom: 88), children: [
              for (final kind in GroupKind.values)
                if (store.activeGroups.any((g) => g.kind == kind)) ...[
                  SectionTitle(switch (kind) {
                    GroupKind.expense => 'Despesas',
                    GroupKind.income => 'Receitas',
                    GroupKind.capital => 'Capital / Património',
                  }),
                  for (final g in store.activeGroups.where((g) => g.kind == kind))
                    _GroupTile(group: g, subtitle: _subtitle(store, stats, g, month)),
                ],
              if (archived.isNotEmpty) ...[
                const SectionTitle('Arquivados'),
                for (final g in archived) _GroupTile(group: g, subtitle: 'Arquivado · ${store.entryCountOf(g.id!)} registo(s)'),
              ],
            ]),
    );
  }

  String _subtitle(FinanceStore store, Stats stats, FinanceGroup g, Period month) {
    final money = store.money;
    final cats = store.categoriesOf(g.id!).length;
    if (g.kind == GroupKind.capital) {
      final total = stats.capitalBySource(groupId: g.id).fold<int>(0, (s, e) => s + e.value);
      return 'Saldo ${money.format(total)} · $cats fonte(s)';
    }
    final v = stats.byGroup(month, g.kind).where((e) => e.key.id == g.id).fold<int>(0, (s, e) => s + e.value);
    final budget = g.monthlyBudget == null ? '' : ' de ${money.format(g.monthlyBudget!)}';
    return 'Este mês: ${money.format(v)}$budget · $cats tipo(s)';
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.subtitle});
  final FinanceGroup group;
  final String subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: ColorIcon(icon: group.icon, color: group.color),
        title: Text(group.name),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupDetailScreen(groupId: group.id!))),
      );
}
