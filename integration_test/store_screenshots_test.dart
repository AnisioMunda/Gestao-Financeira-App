// Percorre o app com dados de demonstração para capturas da loja.
//
// Corre com scripts/store_screenshots.sh, que escuta as linhas "SHOT:<nome>"
// e tira a captura no simulador (com barra de estado limpa).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/app.dart';
import 'package:gest_financ/data/finance_repository.dart';
import 'package:gest_financ/state/finance_store.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'demo_data.dart';

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await Future<void>.delayed(const Duration(milliseconds: 600));
  // ignore: avoid_print
  print('SHOT:$name');
  await Future<void>.delayed(const Duration(milliseconds: 3500));
}

Future<void> pause(WidgetTester tester, [int ms = 1200]) async {
  await tester.pumpAndSettle();
  await Future<void>.delayed(Duration(milliseconds: ms));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('capturas da loja', (tester) async {
    await initializeDateFormatting('pt_PT');
    final dbPath = '${await getDatabasesPath()}/kumbu_store_demo.db';
    if (File(dbPath).existsSync()) await deleteDatabase(dbPath);
    final store = FinanceStore(await FinanceRepository.open(path: dbPath));
    await store.load();

    await tester.pumpWidget(ChangeNotifierProvider.value(value: store, child: const GestFinancApp(showSplash: false)));
    await shot(tester, '01_boas_vindas');

    // Dados de demonstração, como se o utilizador já usasse o app há meses.
    await store.updateSettings(store.settings.copyWith(currencySymbol: 'Kz', symbolAfter: true, decimals: 0, onboarded: true));
    await seedDemoData(store, now: DateTime.now());
    await pause(tester, 800);
    await shot(tester, '02_inicio');

    final nav = find.byType(NavigationBar);
    Future<void> tab(String label) async {
      await tester.tap(find.descendant(of: nav, matching: find.text(label)));
      await pause(tester, 900);
    }

    // Lista vertical do separador visível (os outros ficam escondidos no IndexedStack).
    Finder list() => find
        .byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .hitTestable()
        .first;

    // Rola até o título ficar logo abaixo da barra do topo.
    Future<void> bringToTop(String title) async {
      final f = find.text(title);
      await tester.scrollUntilVisible(f, 300, scrollable: list());
      await pause(tester, 300);
      final dy = tester.getTopLeft(f).dy - 140;
      await tester.dragFrom(const Offset(200, 600), Offset(0, -dy - (dy > 0 ? 18 : -18)));
      await pause(tester, 300);
    }

    await tab('Estatísticas');
    await shot(tester, '03_estatisticas_conclusoes');
    await bringToTop('Onde gasta mais (por grupo)');
    await shot(tester, '04_onde_gasta_mais');
    await bringToTop('Evolução mensal');
    await shot(tester, '05_evolucao_mensal');
    await bringToTop('Capital por fonte');
    await shot(tester, '06_capital');

    await tab('Grupos');
    await shot(tester, '07_grupos');
    await tester.tap(find.text('Despesas da Filha'));
    await pause(tester);
    await shot(tester, '08_grupo_filha');
    await tester.tap(find.byType(BackButton).last);
    await pause(tester, 600);

    await tab('Início');
    await tester.tap(find.text('Registar'));
    await pause(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Despesas da Filha'));
    await pause(tester, 500);
    await tester.enterText(find.widgetWithText(TextField, 'Valor'), '25 000');
    await pause(tester, 500);
    FocusManager.instance.primaryFocus?.unfocus();
    await pause(tester, 600);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Material escolar'));
    final note = find.widgetWithText(TextField, 'Descrição (opcional)');
    await tester.scrollUntilVisible(note, 200, scrollable: list());
    await tester.enterText(note, 'Livros do 2.º trimestre');
    FocusManager.instance.primaryFocus?.unfocus();
    await pause(tester, 600);
    await tester.drag(list(), const Offset(0, 1000));
    await shot(tester, '09_novo_registo');
    await tester.tap(find.byType(BackButton).last);
    await pause(tester, 600);

    await tab('Registos');
    await shot(tester, '10_registos');

    await store.updateSettings(store.settings.copyWith(themeMode: 'dark'));
    await tab('Início');
    await shot(tester, '11_inicio_escuro');
    await tab('Estatísticas');
    await tester.fling(list(), const Offset(0, 4000), 3000); // volta ao topo
    await pause(tester, 600);
    await bringToTop('Evolução mensal');
    await shot(tester, '12_evolucao_escuro');

    // ignore: avoid_print
    print('SHOT:DONE');
  });
}
