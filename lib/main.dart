import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/finance_repository.dart';
import 'state/finance_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_PT');
  final repo = await FinanceRepository.open();
  final store = FinanceStore(repo);
  await store.load();
  runApp(ChangeNotifierProvider.value(value: store, child: const GestFinancApp()));
}
