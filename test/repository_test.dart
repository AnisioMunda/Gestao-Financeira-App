import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gest_financ/data/finance_repository.dart';
import 'package:gest_financ/data/models.dart';
import 'package:gest_financ/data/templates.dart';
import 'package:gest_financ/state/finance_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late FinanceStore store;

  setUp(() async {
    final repo = await FinanceRepository.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    store = FinanceStore(repo);
    await store.load();
  });

  tearDown(() => store.repository.close());

  test('onboarding cria grupos e tipos escolhidos', () async {
    expect(store.settings.onboarded, isFalse);
    await store.completeOnboarding([kTemplates[1], kTemplates[5]], currency: 'MT', symbolAfter: true);
    expect(store.settings.onboarded, isTrue);
    expect(store.settings.currencySymbol, 'MT');
    expect(store.groups.map((g) => g.name), ['Capital', 'Despesas do(a) Filho(a)']);
    expect(store.categoriesOf(store.groups.first.id!).map((c) => c.name), containsAll(['Banco', 'Acções']));
  });

  test('CRUD e regras de apagar', () async {
    final g = await store.saveGroup(const FinanceGroup(name: 'Filha', kind: GroupKind.expense, icon: 'child', color: 1));
    final c = await store.saveCategory(Category(groupId: g.id!, name: 'Escola', icon: 'school', color: 1));
    await store.saveEntry(Entry(groupId: g.id!, categoryId: c.id, amount: 1000, direction: Direction.outflow, date: DateTime(2026, 11, 1)));
    expect(store.entries, hasLength(1));

    // Apagar o tipo mantém o registo, sem tipo.
    await store.deleteCategory(c.id!);
    expect(store.entries.single.categoryId, isNull);

    // Apagar o grupo apaga os registos em cascata.
    await store.deleteGroup(g.id!);
    expect(store.groups, isEmpty);
    expect(store.entries, isEmpty);
  });

  test('backup exporta e importa tudo', () async {
    await store.completeOnboarding(kTemplates.take(2).toList(), currency: 'Kz', symbolAfter: true);
    final g = store.groups.first;
    await store.saveEntry(Entry(groupId: g.id!, amount: 777, direction: Direction.inflow, date: DateTime(2026, 5, 5), note: 'x'));
    final json = jsonDecode(jsonEncode(await store.exportAll())) as Map<String, dynamic>;

    await store.wipe();
    expect(store.groups, isEmpty);
    expect(store.settings.onboarded, isFalse);

    await store.importAll(json);
    expect(store.groups, hasLength(2));
    expect(store.entries.single.amount, 777);
    expect(store.entries.single.note, 'x');
    expect(store.settings.onboarded, isTrue);
  });

  test('import rejeita ficheiro estranho sem tocar nos dados', () async {
    await store.saveGroup(const FinanceGroup(name: 'A', kind: GroupKind.expense, icon: 'home', color: 1));
    expect(() => store.importAll({'foo': 1}), throwsFormatException);
    await store.load();
    expect(store.groups, hasLength(1));
  });
}
