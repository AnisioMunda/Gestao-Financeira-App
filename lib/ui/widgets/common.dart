import 'package:flutter/material.dart';

import '../../core/palette.dart';

/// Ícone redondo colorido para grupos e tipos.
class ColorIcon extends StatelessWidget {
  const ColorIcon({super.key, required this.icon, required this.color, this.size = 40});

  final String icon;
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.15), shape: BoxShape.circle),
      child: Icon(iconFor(icon), color: c, size: size * 0.55),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: t.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: t.textTheme.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.outline), textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
          ?trailing,
        ]),
      );
}

/// Cores para entradas (positivo) e saídas (negativo).
Color amountColor(BuildContext context, int signed) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (signed > 0) return dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
  if (signed < 0) return dark ? const Color(0xFFE57373) : const Color(0xFFC62828);
  return Theme.of(context).colorScheme.onSurface;
}

/// Selector de ícone e cor, usado ao criar grupos e tipos.
class IconColorPicker extends StatelessWidget {
  const IconColorPicker({
    super.key,
    required this.icon,
    required this.color,
    required this.onIcon,
    required this.onColor,
  });

  final String icon;
  final int color;
  final ValueChanged<String> onIcon;
  final ValueChanged<int> onColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Cor', style: t.textTheme.labelLarge),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in kColors)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onColor(c),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: c == color ? Border.all(color: t.colorScheme.onSurface, width: 3) : null,
              ),
              child: c == color ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
            ),
          ),
      ]),
      const SizedBox(height: 16),
      Text('Ícone', style: t.textTheme.labelLarge),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in kIcons.entries)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onIcon(e.key),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: e.key == icon ? Color(color).withValues(alpha: 0.2) : null,
                border: Border.all(color: e.key == icon ? Color(color) : t.colorScheme.outlineVariant),
              ),
              child: Icon(e.value, color: e.key == icon ? Color(color) : t.colorScheme.onSurfaceVariant),
            ),
          ),
      ]),
    ]);
  }
}

Future<bool> confirm(BuildContext context, {required String title, required String message, String confirmLabel = 'Apagar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return r ?? false;
}
