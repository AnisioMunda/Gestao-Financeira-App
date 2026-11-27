import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/templates.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';

/// Primeiro arranque: o utilizador escolhe a moeda e os grupos iniciais (ou
/// nenhum, para construir tudo do zero).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _selected = <int>{0, 1, 2, 3};
  final _currency = TextEditingController(text: 'Kz');
  bool _symbolAfter = true;
  bool _saving = false;

  static const _presets = [('Kz', true), ('MT', true), ('€', true), ('R\$', false), ('\$', false)];

  @override
  void dispose() {
    _currency.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool empty}) async {
    setState(() => _saving = true);
    final chosen = empty ? <GroupTemplate>[] : [for (final i in _selected.toList()..sort()) kTemplates[i]];
    final symbol = _currency.text.trim().isEmpty ? 'Kz' : _currency.text.trim();
    await context.read<FinanceStore>().completeOnboarding(chosen, currency: symbol, symbolAfter: _symbolAfter);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Icon(Icons.account_balance_wallet, size: 56, color: t.colorScheme.primary),
          const SizedBox(height: 12),
          Text('Bem-vindo à sua Gestão Financeira', style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Os seus dados ficam guardados apenas neste telefone — não é preciso conta nem login. '
            'Pode exportar um backup a qualquer momento nas Configurações.',
            style: t.textTheme.bodyMedium,
          ),
          const SectionTitle('Moeda'),
          Wrap(spacing: 8, children: [
            for (final (sym, after) in _presets)
              ChoiceChip(
                label: Text(sym),
                selected: _currency.text == sym,
                onSelected: (_) => setState(() {
                  _currency.text = sym;
                  _symbolAfter = after;
                }),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _currency,
                decoration: const InputDecoration(labelText: 'Símbolo da moeda', border: OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Antes')),
                ButtonSegment(value: true, label: Text('Depois')),
              ],
              selected: {_symbolAfter},
              onSelectionChanged: (s) => setState(() => _symbolAfter = s.first),
            ),
          ]),
          const SectionTitle('Como quer organizar-se?'),
          Text(
            'Escolha grupos para começar. Pode editar, apagar e criar os seus próprios grupos e tipos depois.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < kTemplates.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _selected.contains(i),
              onChanged: (v) => setState(() => v! ? _selected.add(i) : _selected.remove(i)),
              secondary: ColorIcon(icon: kTemplates[i].icon, color: kTemplates[i].color),
              title: Text(kTemplates[i].name),
              subtitle: Text(
                '${kTemplates[i].kind.label} · ${kTemplates[i].categories.map((c) => c.$1).join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving || _selected.isEmpty ? null : () => _finish(empty: false),
            icon: const Icon(Icons.check),
            label: Text('Começar com ${_selected.length} grupo(s)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _saving ? null : () => _finish(empty: true),
            child: const Text('Começar do zero (criar os meus grupos)'),
          ),
        ]),
      ),
    );
  }
}
