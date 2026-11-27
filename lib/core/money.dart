import 'package:intl/intl.dart';

import '../data/models.dart';

/// Formatação e leitura de valores monetários conforme as preferências.
class Money {
  Money(this.settings)
      : _fmt = NumberFormat.decimalPatternDigits(locale: 'pt_PT', decimalDigits: settings.decimals),
        _compact = NumberFormat.compact(locale: 'pt_PT');

  final AppSettings settings;
  final NumberFormat _fmt;
  final NumberFormat _compact;

  String _wrap(String n) => settings.symbolAfter
      ? '$n ${settings.currencySymbol}'
      : '${settings.currencySymbol} $n';

  /// Formata cêntimos: 123456 → "1 234,56 Kz".
  String format(int cents, {bool signed = false}) {
    final value = cents / 100;
    final s = _wrap(_fmt.format(value.abs()));
    if (cents < 0) return '-$s';
    if (signed && cents > 0) return '+$s';
    return s;
  }

  /// Versão curta para eixos de gráficos: "12,3 mil".
  String compact(num cents) => _compact.format(cents / 100);

  /// Converte o texto escrito pelo utilizador em cêntimos.
  /// Aceita "1234,5", "1.234,50", "1 234.50", "1234".
  static int? parse(String input) {
    var s = input.trim().replaceAll(RegExp(r'[\s ]'), '');
    if (s.isEmpty) return null;
    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');
    final decimalSep = lastComma > lastDot ? ',' : '.';
    final decimalIdx = decimalSep == ',' ? lastComma : lastDot;
    // Separador decimal só se tiver 1–2 dígitos depois; senão é de milhares.
    final hasDecimals = decimalIdx >= 0 && s.length - decimalIdx - 1 <= 2 && s.length - decimalIdx - 1 > 0;
    String intPart;
    String decPart = '';
    if (hasDecimals) {
      intPart = s.substring(0, decimalIdx);
      decPart = s.substring(decimalIdx + 1);
    } else {
      intPart = s;
    }
    intPart = intPart.replaceAll(RegExp(r'[.,]'), '');
    if (!RegExp(r'^\d+$').hasMatch(intPart) || !RegExp(r'^\d*$').hasMatch(decPart)) return null;
    return int.parse(intPart) * 100 + int.parse(decPart.padRight(2, '0'));
  }

  /// Texto para preencher um campo de edição a partir de cêntimos.
  static String toInput(int cents) {
    final units = cents ~/ 100;
    final dec = cents % 100;
    return dec == 0 ? '$units' : '$units,${dec.toString().padLeft(2, '0')}';
  }
}
