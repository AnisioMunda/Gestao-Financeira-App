import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';

/// Abre a folha para criar/editar um tipo (categoria) de [group].
Future<Category?> showCategoryForm(BuildContext context, FinanceGroup group, {Category? category}) =>
    showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CategoryForm(group: group, category: category),
    );

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({required this.group, this.category});
  final FinanceGroup group;
  final Category? category;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late String _icon = widget.category?.icon ?? 'other';
  late int _color = widget.category?.color ?? widget.group.color;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final c = (widget.category ?? Category(groupId: widget.group.id!, name: name, icon: _icon, color: _color))
        .copyWith(name: name, icon: _icon, color: _color);
    final saved = await context.read<FinanceStore>().saveCategory(c);
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.group.kind.categoryLabel;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${widget.category == null ? 'Adicionar' : 'Editar'} ${label.toLowerCase()}',
              style: Theme.of(context).textTheme.titleLarge),
          Text('Grupo: ${widget.group.name}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Row(children: [
            ColorIcon(icon: _icon, color: _color, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _name,
                autofocus: widget.category == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nome', border: OutlineInputBorder()),
                onSubmitted: (_) => _save(),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          IconColorPicker(
            icon: _icon,
            color: _color,
            onIcon: (v) => setState(() => _icon = v),
            onColor: (v) => setState(() => _color = v),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
