import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/core/money.dart';
import 'package:gest_financ/data/models.dart';

void main() {
  group('Money.parse', () {
    test('aceita vários formatos', () {
      expect(Money.parse('1234'), 123400);
      expect(Money.parse('1234,5'), 123450);
      expect(Money.parse('1234.56'), 123456);
      expect(Money.parse('1.234,56'), 123456);
      expect(Money.parse('1,234.56'), 123456);
      expect(Money.parse('1 234,56'), 123456);
      expect(Money.parse('1.234'), 123400); // ponto de milhares
      expect(Money.parse('0,05'), 5);
    });

    test('rejeita texto inválido', () {
      expect(Money.parse(''), isNull);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('12a'), isNull);
    });
  });

  test('toInput faz o caminho inverso', () {
    expect(Money.toInput(123400), '1234');
    expect(Money.toInput(123405), '1234,05');
    expect(Money.parse(Money.toInput(98765)), 98765);
  });

  test('format respeita símbolo e posição', () {
    final kz = Money(const AppSettings(currencySymbol: 'Kz', symbolAfter: true));
    expect(kz.format(123456), endsWith(' Kz'));
    expect(kz.format(123456), contains('234,56'));
    expect(kz.format(-500), startsWith('-'));
    expect(kz.format(500, signed: true), startsWith('+'));
    final eur = Money(const AppSettings(currencySymbol: '€', symbolAfter: false, decimals: 0));
    expect(eur.format(1000000), startsWith('€ '));
    expect(eur.format(1000000), isNot(contains(',')));
  });
}
