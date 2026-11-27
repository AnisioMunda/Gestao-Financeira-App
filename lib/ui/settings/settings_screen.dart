import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/backup_service.dart';
import '../../state/finance_store.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final s = store.settings;
    final messenger = ScaffoldMessenger.of(context);

    Future<void> editCurrency() async {
      final ctrl = TextEditingController(text: s.currencySymbol);
      final v = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Símbolo da moeda'),
          content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'Kz, MT, €, R\$…')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Guardar')),
          ],
        ),
      );
      if (v != null && v.isNotEmpty) await store.updateSettings(s.copyWith(currencySymbol: v));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(children: [
        const SectionTitle('Moeda'),
        ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: const Text('Símbolo'),
          subtitle: Text('Exemplo: ${store.money.format(123456)}'),
          trailing: Text(s.currencySymbol, style: Theme.of(context).textTheme.titleMedium),
          onTap: editCurrency,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.swap_horiz),
          title: const Text('Símbolo depois do valor'),
          value: s.symbolAfter,
          onChanged: (v) => store.updateSettings(s.copyWith(symbolAfter: v)),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.exposure),
          title: const Text('Mostrar casas decimais'),
          value: s.decimals > 0,
          onChanged: (v) => store.updateSettings(s.copyWith(decimals: v ? 2 : 0)),
        ),
        const SectionTitle('Aparência'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'system', icon: Icon(Icons.brightness_auto), label: Text('Sistema')),
              ButtonSegment(value: 'light', icon: Icon(Icons.light_mode), label: Text('Claro')),
              ButtonSegment(value: 'dark', icon: Icon(Icons.dark_mode), label: Text('Escuro')),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => store.updateSettings(s.copyWith(themeMode: v.first)),
          ),
        ),
        const SectionTitle('Os seus dados'),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Os dados estão guardados apenas neste telefone. Se apagar a aplicação ou limpar os seus dados, '
            'perde tudo. Exporte um backup regularmente e guarde-o (e-mail, Drive, WhatsApp…).',
          ),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (tileContext) => ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Exportar backup'),
            subtitle: Text('${store.groups.length} grupos · ${store.entries.length} registos'),
            onTap: () async {
              final box = tileContext.findRenderObject() as RenderBox?;
              final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
              try {
                await BackupService(store).export(origin: origin);
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('Falha ao exportar: $e')));
              }
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.download),
          title: const Text('Importar backup'),
          subtitle: const Text('Substitui todos os dados actuais'),
          onTap: () async {
            final ok = await confirm(context,
                title: 'Importar backup?',
                message: 'Todos os dados actuais serão substituídos pelos do ficheiro.',
                confirmLabel: 'Escolher ficheiro');
            if (!ok) return;
            try {
              final done = await BackupService(store).import();
              if (done) messenger.showSnackBar(const SnackBar(content: Text('Backup importado com sucesso')));
            } on FormatException catch (e) {
              messenger.showSnackBar(SnackBar(content: Text(e.message)));
            } catch (e) {
              messenger.showSnackBar(SnackBar(content: Text('Falha ao importar: $e')));
            }
          },
        ),
        ListTile(
          leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
          title: Text('Apagar todos os dados', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          subtitle: const Text('Recomeça do zero'),
          onTap: () async {
            final ok = await confirm(context,
                title: 'Apagar tudo?',
                message: 'Grupos, tipos, registos e preferências serão apagados. Esta acção não pode ser desfeita.',
                confirmLabel: 'Apagar tudo');
            if (!ok || !context.mounted) return;
            Navigator.of(context).popUntil((r) => r.isFirst);
            await store.wipe();
          },
        ),
        const SizedBox(height: 32),
      ]),
    );
  }
}
