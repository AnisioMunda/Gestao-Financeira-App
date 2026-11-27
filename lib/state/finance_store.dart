import 'package:flutter/foundation.dart' show ChangeNotifier, visibleForTesting;

import '../core/money.dart';
import '../data/finance_repository.dart';
import '../data/models.dart';
import '../data/stats.dart';
import '../data/templates.dart';

/// Estado global da aplicação. Mantém em memória os grupos, tipos e registos
/// (volumes de uma pessoa cabem bem em memória) e grava tudo no SQLite.
class FinanceStore extends ChangeNotifier {
  FinanceStore(this._repo);

  final FinanceRepository _repo;

  AppSettings settings = const AppSettings();
  List<FinanceGroup> groups = [];
  List<Category> categories = [];
  List<Entry> entries = [];
  bool loaded = false;

  Money get money => Money(settings);

  Stats get stats => Stats(groups: groups, categories: categories, entries: entries);

  List<FinanceGroup> get activeGroups => groups.where((g) => !g.archived).toList();

  FinanceGroup? groupById(int? id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  Category? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Category> categoriesOf(int groupId, {bool includeArchived = false}) =>
      categories.where((c) => c.groupId == groupId && (includeArchived || !c.archived)).toList();

  int entryCountOf(int groupId) => entries.where((e) => e.groupId == groupId).length;

  Future<void> load() async {
    settings = await _repo.loadSettings();
    groups = await _repo.groups();
    categories = await _repo.categories();
    entries = await _repo.entries();
    loaded = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------- Settings

  Future<void> updateSettings(AppSettings s) async {
    settings = s;
    notifyListeners();
    await _repo.saveSettings(s);
  }

  /// Cria os grupos escolhidos no primeiro arranque.
  Future<void> completeOnboarding(List<GroupTemplate> templates, {required String currency, required bool symbolAfter}) async {
    var order = 0;
    for (final t in templates) {
      final g = await _repo.saveGroup(FinanceGroup(
        name: t.name,
        kind: t.kind,
        icon: t.icon,
        color: t.color,
        sortOrder: order++,
      ));
      for (final (name, icon) in t.categories) {
        await _repo.saveCategory(Category(groupId: g.id!, name: name, icon: icon, color: t.color));
      }
    }
    await _repo.saveSettings(settings.copyWith(onboarded: true, currencySymbol: currency, symbolAfter: symbolAfter));
    await load();
  }

  // ------------------------------------------------------------------ Groups

  Future<FinanceGroup> saveGroup(FinanceGroup g) async {
    final toSave = g.id == null
        ? g.copyWith(sortOrder: groups.isEmpty ? 0 : groups.map((e) => e.sortOrder).reduce((a, b) => a > b ? a : b) + 1)
        : g;
    final saved = await _repo.saveGroup(toSave);
    groups = await _repo.groups();
    notifyListeners();
    return saved;
  }

  Future<void> deleteGroup(int id) async {
    await _repo.deleteGroup(id);
    await load();
  }

  Future<void> reorderGroups(List<FinanceGroup> ordered) async {
    for (var i = 0; i < ordered.length; i++) {
      await _repo.saveGroup(ordered[i].copyWith(sortOrder: i));
    }
    groups = await _repo.groups();
    notifyListeners();
  }

  // -------------------------------------------------------------- Categories

  Future<Category> saveCategory(Category c) async {
    final saved = await _repo.saveCategory(c);
    categories = await _repo.categories();
    notifyListeners();
    return saved;
  }

  Future<void> deleteCategory(int id) async {
    await _repo.deleteCategory(id);
    categories = await _repo.categories();
    entries = await _repo.entries();
    notifyListeners();
  }

  // ----------------------------------------------------------------- Entries

  Future<void> saveEntry(Entry e) async {
    await _repo.saveEntry(e);
    entries = await _repo.entries();
    notifyListeners();
  }

  Future<void> deleteEntry(int id) async {
    await _repo.deleteEntry(id);
    entries = await _repo.entries();
    notifyListeners();
  }

  // ------------------------------------------------------------------ Backup

  Future<Map<String, Object?>> exportAll() => _repo.exportAll();

  Future<void> importAll(Map<String, Object?> data) async {
    await _repo.importAll(data);
    await load();
  }

  Future<void> wipe() async {
    await _repo.wipe();
    await load();
  }

  @visibleForTesting
  FinanceRepository get repository => _repo;
}
