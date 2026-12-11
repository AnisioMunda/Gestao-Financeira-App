import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/app.dart';
import 'package:gest_financ/data/finance_repository.dart';
import 'package:gest_financ/state/finance_store.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  testWidgets('primeiro arranque → registar despesa → ver estatísticas', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    late FinanceStore store;
    await tester.runAsync(() async {
      await initializeDateFormatting('pt_PT');
      final repo = await FinanceRepository.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
      store = FinanceStore(repo);
      await store.load();
    });

    await tester.pumpWidget(ChangeNotifierProvider.value(value: store, child: const GestFinancApp(showSplash: false)));
    expect(find.text('Bem-vindo ao Kumbu'), findsOneWidget);

    // Começar com os 4 grupos pré-seleccionados.
    final start = find.textContaining('Começar com');
    await tester.scrollUntilVisible(start, 300, scrollable: find.byType(Scrollable).first);
    await tester.runAsync(() async {
      await tester.tap(start);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.text('Saldo do mês'), findsOneWidget);
    expect(store.groups, hasLength(4));

    // Novo registo no grupo "Casa", tipo "Energia".
    await tester.tap(find.text('Registar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Casa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Valor'), '1500,50');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Energia'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Guardar');
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).first);
    await tester.runAsync(() async {
      await tester.tap(save);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(store.entries.single.amount, 150050);
    expect(find.text('Energia'), findsWidgets);

    // Estatísticas mostram o grupo como maior gasto.
    await tester.tap(find.text('Estatísticas').last);
    await tester.pumpAndSettle();
    expect(find.text('Maior fonte de gastos: Casa'), findsOneWidget);

    await tester.runAsync(() => store.repository.close());
  });
}
