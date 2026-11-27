import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/stats.dart';
import 'common.dart';

/// Cores de série validadas para daltonismo (azul / laranja), com passos
/// próprios para o modo escuro.
class SeriesColors {
  static Color income(BuildContext c) => _dark(c) ? const Color(0xFF338CED) : const Color(0xFF257DE0);
  static Color expense(BuildContext c) => _dark(c) ? const Color(0xFFE76624) : const Color(0xFFF47230);
  static bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
}

/// Uma linha de uma lista de barras ordenadas.
class RankedItem {
  const RankedItem({required this.label, required this.value, required this.icon, required this.color, this.onTap});
  final String label;
  final int value;
  final String icon;
  final int color;
  final VoidCallback? onTap;
}

/// Barras horizontais ordenadas (maior primeiro), numa só cor; o ícone
/// colorido identifica cada grupo/tipo. Mostra valor e percentagem do total.
class RankedBars extends StatelessWidget {
  const RankedBars({super.key, required this.items, required this.money, this.maxItems = 8});

  final List<RankedItem> items;
  final Money money;
  final int maxItems;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final positives = items.where((i) => i.value > 0).toList();
    final total = positives.fold<int>(0, (s, i) => s + i.value);
    final max = positives.isEmpty ? 1 : positives.map((i) => i.value).reduce((a, b) => a > b ? a : b);

    // Cauda dobrada em "Outros" para não ultrapassar maxItems linhas.
    var shown = items;
    if (items.length > maxItems) {
      final rest = items.sublist(maxItems - 1);
      shown = [
        ...items.take(maxItems - 1),
        RankedItem(
          label: 'Outros (${rest.length})',
          value: rest.fold(0, (s, i) => s + i.value),
          icon: 'other',
          color: 0xFF9E9E9E,
        ),
      ];
    }

    return Column(children: [
      for (final i in shown)
        InkWell(
          onTap: i.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(children: [
              ColorIcon(icon: i.icon, color: i.color, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(i.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyMedium)),
                    Text(money.format(i.value), style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    SizedBox(
                      width: 44,
                      child: Text(
                        total == 0 || i.value <= 0 ? '' : '${(i.value * 100 / total).round()}%',
                        textAlign: TextAlign.right,
                        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  LayoutBuilder(
                    builder: (_, c) => Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 8,
                        width: i.value <= 0 ? 0 : (c.maxWidth * i.value / max).clamp(4, c.maxWidth),
                        decoration: BoxDecoration(color: t.colorScheme.primary, borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class Legend extends StatelessWidget {
  const Legend({super.key, required this.items});
  final List<(String, Color)> items;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 16, children: [
        for (final (label, color) in items)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
      ]);
}

/// Colunas agrupadas: receitas vs despesas por mês. Toque numa coluna para ver
/// os valores.
class MonthlyBarsChart extends StatelessWidget {
  const MonthlyBarsChart({super.key, required this.months, required this.money});

  final List<MonthTotals> months;
  final Money money;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final inc = SeriesColors.income(context);
    final exp = SeriesColors.expense(context);
    final maxY = months.fold<int>(0, (m, e) => [m, e.income, e.expense].reduce((a, b) => a > b ? a : b));
    final top = maxY == 0 ? 100.0 : maxY * 1.15;
    final labelStyle = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant);

    return Column(children: [
      Legend(items: [('Receitas', inc), ('Despesas', exp)]),
      const SizedBox(height: 12),
      SizedBox(
        height: 200,
        child: BarChart(BarChartData(
          maxY: top,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: top / 4,
            getDrawingHorizontalLine: (_) => FlLine(color: t.colorScheme.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: top / 4,
                getTitlesWidget: (v, meta) => v == meta.max
                    ? const SizedBox.shrink()
                    : SideTitleWidget(meta: meta, child: Text(money.compact(v), style: labelStyle)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= months.length) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(DateFormat.MMM('pt_PT').format(months[i].month).replaceAll('.', ''), style: labelStyle),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => t.colorScheme.inverseSurface,
              getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                '${DateFormat.yMMM('pt_PT').format(months[group.x].month)}\n',
                TextStyle(color: t.colorScheme.onInverseSurface, fontWeight: FontWeight.w600),
                children: [
                  TextSpan(
                    text: '${rodIndex == 0 ? 'Receitas' : 'Despesas'}: ${money.format(rod.toY.round())}',
                    style: TextStyle(color: t.colorScheme.onInverseSurface, fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < months.length; i++)
              BarChartGroupData(x: i, barsSpace: 2, barRods: [
                _rod(months[i].income.toDouble(), inc),
                _rod(months[i].expense.toDouble(), exp),
              ]),
          ],
        )),
      ),
    ]);
  }

  BarChartRodData _rod(double v, Color c) => BarChartRodData(
        toY: v,
        color: c,
        width: 10,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      );
}

/// Linha única: evolução do património (capital) ao fim de cada mês.
class CapitalLineChart extends StatelessWidget {
  const CapitalLineChart({super.key, required this.points, required this.money});

  /// (mês, saldo no fim desse mês)
  final List<(DateTime, int)> points;
  final Money money;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final color = SeriesColors.income(context);
    final values = points.map((p) => p.$2.toDouble()).toList();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final pad = (maxV - minV).abs() < 1 ? (maxV.abs() * 0.1 + 100) : (maxV - minV) * 0.15;
    final minY = minV >= 0 && minV - pad < 0 ? 0.0 : minV - pad;
    final maxY = maxV + pad;
    final labelStyle = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant);

    return SizedBox(
      height: 180,
      child: LineChart(LineChartData(
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 4,
          getDrawingHorizontalLine: (_) => FlLine(color: t.colorScheme.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: (maxY - minY) / 4,
              getTitlesWidget: (v, meta) => v == meta.max || v == meta.min
                  ? const SizedBox.shrink()
                  : SideTitleWidget(meta: meta, child: Text(money.compact(v), style: labelStyle)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= points.length || v != i.toDouble()) return const SizedBox.shrink();
                // Com muitos meses, mostra um rótulo sim, outro não.
                if (points.length > 6 && i.isOdd && i != points.length - 1) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  child: Text(DateFormat.MMM('pt_PT').format(points[i].$1).replaceAll('.', ''), style: labelStyle),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => t.colorScheme.inverseSurface,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${DateFormat.yMMM('pt_PT').format(points[s.x.toInt()].$1)}\n${money.format(s.y.round())}',
                  TextStyle(color: t.colorScheme.onInverseSurface),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), values[i])],
            color: color,
            barWidth: 2,
            isCurved: false,
            dotData: FlDotData(
              getDotPainter: (_, _, _, _) =>
                  FlDotCirclePainter(radius: 4, color: color, strokeWidth: 2, strokeColor: t.colorScheme.surface),
            ),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
          ),
        ],
      )),
    );
  }
}
