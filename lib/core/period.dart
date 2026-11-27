import 'package:intl/intl.dart';

/// Intervalo de datas [start, end) usado nos filtros e estatísticas.
class Period {
  const Period(this.start, this.end, this.label);

  final DateTime start;
  final DateTime end; // exclusivo
  final String label;

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  int get days => end.difference(start).inDays.clamp(1, 1 << 30);

  /// Período imediatamente anterior com a mesma duração (em meses quando
  /// aplicável), para comparações.
  Period previous() {
    final months = (end.year - start.year) * 12 + end.month - start.month;
    if (start.day == 1 && end.day == 1 && months > 0) {
      return Period(DateTime(start.year, start.month - months), start, 'Período anterior');
    }
    return Period(start.subtract(end.difference(start)), start, 'Período anterior');
  }

  static Period month(DateTime ref) {
    final s = DateTime(ref.year, ref.month);
    final label = DateFormat.yMMMM('pt_PT').format(s);
    return Period(s, DateTime(ref.year, ref.month + 1), label[0].toUpperCase() + label.substring(1));
  }

  static Period lastMonths(int n, DateTime now) =>
      Period(DateTime(now.year, now.month - n + 1), DateTime(now.year, now.month + 1), 'Últimos $n meses');

  static Period year(DateTime now) => Period(DateTime(now.year), DateTime(now.year + 1), 'Ano ${now.year}');

  static Period all() => Period(DateTime(1970), DateTime(9999), 'Todo o histórico');
}
