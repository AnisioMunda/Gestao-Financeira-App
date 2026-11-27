import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../core/palette.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../groups/category_form.dart';
import '../groups/group_form.dart';
import '../widgets/common.dart';

/// Criar ou editar um registo (movimento).
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, this.entry, this.initialGroupId});

  final Entry? entry;
  final int? initialGroupId;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  late final _amount = TextEditingController(text: widget.entry == null ? '' : Money.toInput(widget.entry!.amount));
  late final _note = TextEditingController(text: widget.entry?.note ?? '');
  int? _groupId;
  int? _categoryId;
  Direction _direction = Direction.outflow;
  late DateTime _date = widget.entry?.date ?? DateTime.now();
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final store = context.read<FinanceStore>();
    final e = widget.entry;
    if (e != null) {
      _groupId = e.groupId;
      _categoryId = e.categoryId;
      _direction = e.direction;
    } else {
      final groups = store.activeGroups;
      _groupId = widget.initialGroupId ?? (groups.isEmpty ? null : groups.first.id);
      _direction = store.groupById(_groupId)?.kind.defaultDirection ?? Direction.outflow;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _selectGroup(FinanceGroup g) => setState(() {
        if (_groupId != g.id) _categoryId = null;
        _groupId = g.id;
        _direction = g.kind.defaultDirection;
      });

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
  }

  Future<void> _save() async {
    final cents = Money.parse(_amount.text);
    if (cents == null || cents <= 0) {
      setState(() => _amountError = 'Indique um valor maior que zero');
      return;
    }
    if (_groupId == null) return;
    final store = context.read<FinanceStore>();
    final e = Entry(
      id: widget.entry?.id,
      groupId: _groupId!,
      categoryId: _categoryId,
      amount: cents,
      direction: _direction,
      date: _date,
      note: _note.text.trim(),
    );
    await store.saveEntry(e);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, title: 'Apagar registo?', message: 'Esta acção não pode ser desfeita.');
    if (!ok || !mounted) return;
    await context.read<FinanceStore>().deleteEntry(widget.entry!.id!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final t = Theme.of(context);
    final groups = store.activeGroups;
    final group = store.groupById(_groupId);
    // Ao editar, mantém visível o grupo mesmo que esteja arquivado.
    final visibleGroups = [...groups, if (group != null && group.archived) group];

    if (visibleGroups.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Novo registo')),
        body: EmptyState(
          icon: Icons.folder_open,
          title: 'Crie primeiro um grupo',
          message: 'Os registos pertencem a grupos (ex.: Casa, Capital, Despesas da Filha).',
          action: FilledButton(
            onPressed: () async {
              final g = await Navigator.push<FinanceGroup>(
                  context, MaterialPageRoute(builder: (_) => const GroupFormScreen()));
              if (g != null) _selectGroup(g);
            },
            child: const Text('Criar grupo'),
          ),
        ),
      );
    }

    final cats = group == null ? <Category>[] : store.categoriesOf(group.id!);
    final signed = _direction.sign;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'Novo registo' : 'Editar registo'),
        actions: [
          if (widget.entry != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline), tooltip: 'Apagar'),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Grupo', style: t.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in visibleGroups)
            ChoiceChip(
              avatar: Icon(iconFor(g.icon), size: 18, color: Color(g.color)),
              label: Text(g.name),
              selected: g.id == _groupId,
              onSelected: (_) => _selectGroup(g),
            ),
        ]),
        if (group != null && group.kind == GroupKind.capital) ...[
          const SizedBox(height: 16),
          SegmentedButton<Direction>(
            segments: const [
              ButtonSegment(value: Direction.inflow, icon: Icon(Icons.add), label: Text('Entrada / valorização')),
              ButtonSegment(value: Direction.outflow, icon: Icon(Icons.remove), label: Text('Saída / perda')),
            ],
            selected: {_direction},
            onSelectionChanged: (s) => setState(() => _direction = s.first),
          ),
        ],
        if (group != null && group.kind == GroupKind.expense) ...[
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: _direction == Direction.inflow,
            onChanged: (v) => setState(() => _direction = v! ? Direction.inflow : Direction.outflow),
            title: const Text('É um reembolso / devolução'),
            subtitle: const Text('Reduz o total gasto neste grupo'),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _amount,
          autofocus: widget.entry == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: t.textTheme.headlineMedium?.copyWith(color: amountColor(context, signed), fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: 'Valor',
            border: const OutlineInputBorder(),
            prefixIcon: Icon(_direction == Direction.inflow ? Icons.south_west : Icons.north_east,
                color: amountColor(context, signed)),
            suffixText: store.settings.currencySymbol,
            errorText: _amountError,
          ),
          onChanged: (_) {
            if (_amountError != null) setState(() => _amountError = null);
          },
        ),
        if (group != null) ...[
          const SizedBox(height: 20),
          Text(group.kind.categoryLabel, style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in cats)
              ChoiceChip(
                avatar: ColorIcon(icon: c.icon, color: c.color, size: 22),
                label: Text(c.name),
                selected: c.id == _categoryId,
                onSelected: (sel) => setState(() => _categoryId = sel ? c.id : null),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Novo'),
              onPressed: () async {
                final c = await showCategoryForm(context, group);
                if (c != null) setState(() => _categoryId = c.id);
              },
            ),
          ]),
        ],
        const SizedBox(height: 20),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(DateFormat.yMMMMEEEEd('pt_PT').format(_date)),
          trailing: const Icon(Icons.edit_calendar),
          onTap: _pickDate,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Descrição (opcional)', border: OutlineInputBorder()),
          maxLines: 2,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('Guardar')),
      ]),
    );
  }
}
