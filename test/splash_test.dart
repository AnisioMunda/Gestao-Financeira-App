import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/ui/splash/splash_screen.dart';

void main() {
  testWidgets('abertura mostra o logotipo e depois passa para a app', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashGate(child: Text('app'))));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('app'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Gestão das suas finanças'), findsOneWidget);
    expect(find.bySemanticsLabel('Kumbu'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('desligada, vai direto para a app', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashGate(enabled: false, child: Text('app'))));
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });
}
