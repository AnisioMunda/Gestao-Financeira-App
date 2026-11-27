import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';

/// Criar ou editar um grupo de gestão.
class GroupFormScreen extends StatefulWidget {
  const GroupFormScreen({super.key, this.group});
  final FinanceGroup? group;

  @override
  State<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends State<GroupFormScreen> {
  late final _name = TextEditingController(text: widget.group?.name ?? '');
  late final _budget = TextEditingController(
      text: widget.group?.monthlyBudget == null ? '' : Money.toInput(widget.group!.monthlyBudget!));
  late GroupKind _kind = widget.group?.kind ?? GroupKind.expense;
  late String _icon = widget.group?.icon ?? 'wallet';
  late int _color = widget.group?.color ?? 0xFF1E88E5;
  String? _error;

  bool get _editing => widget.group != null;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Indique um nome');
      return;
    }
    final budgetText = _budget.text.trim();
    final budget = budgetText.isEmpty ? null : Money.parse(budgetText);
    if (budgetText.isNotEmpty && budget == null) {
      setState(() => _error = 'Valor de orçamento inválido');
      return;
    }
    final store = context.read<FinanceStore>();
    final g = (widget.group ?? FinanceGroup(name: name, kind: _kind, icon: _icon, color: _color))
        .copyWith(name: name, kind: _kind, icon: _icon, color: _color, monthlyBudget: () => budget);
    final saved = await store.saveGroup(g);
    if (mounted) Navigator.pop(context, saved);
  }

  String get _budgetLabel => switch (_kind) {
        GroupKind.expense => 'Limite de gastos mensal (opcional)',
        GroupKind.income => 'Meta de receita mensal (opcional)',
        GroupKind.capital => 'Meta de aplicação mensal (opcional)',
      };

  String get _kindHelp => switch (_kind) {
        GroupKind.expense => 'Saídas de dinheiro. Ex.: Casa, Despesas da Filha, Transporte.',
        GroupKind.income => 'Entradas de dinheiro. Ex.: Salário, Negócio, Rendas.',
        GroupKind.capital =>
          'Património em várias fontes (Banco, Acções, Poupança…). Regista depósitos e levantamentos; '
              'mostra o saldo acumulado e não conta como despesa/receita.',
      };

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final hasEntries = _editing && store.entryCountOf(widget.group!.id!) > 0;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar grupo' : 'Novo grupo')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          ColorIcon(icon: _icon, color: _color, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: 'Nome do grupo', border: const OutlineInputBorder(), errorText: _error),
            ),
          ),
        ]),
        const SizedBox(height: 20),
        Text('Natureza do grupo', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<GroupKind>(
          segments: [for (final k in GroupKind.values) ButtonSegment(value: k, label: Text(k.label))],
          selected: {_kind},
          onSelectionChanged: hasEntries ? null : (s) => setState(() => _kind = s.first),
        ),
        const SizedBox(height: 6),
        Text(
          hasEntries ? '$_kindHelp\n(Não é possível mudar a natureza de um grupo com registos.)' : _kindHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _budget,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: _budgetLabel,
            border: const OutlineInputBorder(),
            suffixText: store.settings.currencySymbol,
          ),
        ),
        const SizedBox(height: 20),
        IconColorPicker(
          icon: _icon,
          color: _color,
          onIcon: (v) => setState(() => _icon = v),
          onColor: (v) => setState(() => _color = v),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('Guardar')),
      ]),
    );
  }
}
