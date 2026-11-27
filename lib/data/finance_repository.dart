import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Acesso à base de dados SQLite guardada localmente no telefone.
///
/// Nenhum dado sai do dispositivo: se o utilizador apagar a aplicação ou os
/// seus dados, tudo é perdido (excepto se tiver exportado um backup).
class FinanceRepository {
  FinanceRepository(this._db);

  final Database _db;

  static const _schemaVersion = 1;

  /// Abre (ou cria) a base de dados. [factory] e [path] permitem usar uma
  /// base em memória nos testes.
  static Future<FinanceRepository> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'gest_financ.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _createSchema(db),
      ),
    );
    return FinanceRepository(db);
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE groups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        monthly_budget INTEGER,
        sort_order INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        group_id INTEGER NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE TABLE entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        group_id INTEGER NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        amount INTEGER NOT NULL,
        direction TEXT NOT NULL,
        date INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )''');
    batch.execute('CREATE INDEX idx_entries_date ON entries(date)');
    batch.execute('CREATE INDEX idx_entries_group ON entries(group_id)');
    await batch.commit(noResult: true);
  }

  Future<void> close() => _db.close();

  // ---------------------------------------------------------------- Settings

  Future<AppSettings> loadSettings() async {
    final rows = await _db.query('settings');
    return AppSettings.fromMap({for (final r in rows) r['key'] as String: r['value'] as String});
  }

  Future<void> saveSettings(AppSettings s) async {
    final batch = _db.batch();
    s.toMap().forEach((k, v) {
      batch.insert('settings', {'key': k, 'value': v}, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }

  // ------------------------------------------------------------------ Groups

  Future<List<FinanceGroup>> groups() async =>
      (await _db.query('groups', orderBy: 'sort_order, id')).map(FinanceGroup.fromMap).toList();

  Future<FinanceGroup> saveGroup(FinanceGroup g) async {
    final map = g.toMap()..remove('id');
    if (g.id == null) {
      final id = await _db.insert('groups', map);
      return g.copyWith(id: id);
    }
    await _db.update('groups', map, where: 'id = ?', whereArgs: [g.id]);
    return g;
  }

  /// Apaga o grupo e, em cascata, os seus tipos e registos.
  Future<void> deleteGroup(int id) => _db.delete('groups', where: 'id = ?', whereArgs: [id]);

  // -------------------------------------------------------------- Categories

  Future<List<Category>> categories() async =>
      (await _db.query('categories', orderBy: 'name COLLATE NOCASE')).map(Category.fromMap).toList();

  Future<Category> saveCategory(Category c) async {
    final map = c.toMap()..remove('id');
    if (c.id == null) {
      final id = await _db.insert('categories', map);
      return c.copyWith(id: id);
    }
    await _db.update('categories', map, where: 'id = ?', whereArgs: [c.id]);
    return c;
  }

  /// Os registos deste tipo ficam "sem tipo" (não são apagados).
  Future<void> deleteCategory(int id) => _db.delete('categories', where: 'id = ?', whereArgs: [id]);

  // ----------------------------------------------------------------- Entries

  Future<List<Entry>> entries() async =>
      (await _db.query('entries', orderBy: 'date DESC, id DESC')).map(Entry.fromMap).toList();

  Future<Entry> saveEntry(Entry e) async {
    final map = e.toMap()..remove('id');
    if (e.id == null) {
      final id = await _db.insert('entries', map);
      return e.copyWith(id: id);
    }
    await _db.update('entries', map, where: 'id = ?', whereArgs: [e.id]);
    return e;
  }

  Future<void> deleteEntry(int id) => _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  // ------------------------------------------------------------------ Backup

  static const backupFormat = 'gest_financ_backup';
  static const backupVersion = 1;

  Future<Map<String, Object?>> exportAll() async => {
        'format': backupFormat,
        'version': backupVersion,
        'exported_at': DateTime.now().toIso8601String(),
        'settings': (await loadSettings()).toMap(),
        'groups': await _db.query('groups'),
        'categories': await _db.query('categories'),
        'entries': await _db.query('entries'),
      };

  /// Substitui **todos** os dados pelos do backup. Corre numa transacção:
  /// se o ficheiro for inválido nada é alterado.
  Future<void> importAll(Map<String, Object?> data) async {
    if (data['format'] != backupFormat) {
      throw const FormatException('Este ficheiro não é um backup do Gestão Financeira.');
    }
    List<Map<String, Object?>> rows(String key) =>
        ((data[key] as List?) ?? const []).map((r) => Map<String, Object?>.from(r as Map)).toList();

    await _db.transaction((txn) async {
      await txn.delete('entries');
      await txn.delete('categories');
      await txn.delete('groups');
      for (final r in rows('groups')) {
        await txn.insert('groups', FinanceGroup.fromMap(r).toMap());
      }
      for (final r in rows('categories')) {
        await txn.insert('categories', Category.fromMap(r).toMap());
      }
      for (final r in rows('entries')) {
        await txn.insert('entries', Entry.fromMap(r).toMap());
      }
      final settings = Map<String, String>.from((data['settings'] as Map?) ?? const {});
      settings['onboarded'] = '1';
      for (final e in settings.entries) {
        await txn.insert('settings', {'key': e.key, 'value': e.value},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// Apaga todos os registos, grupos e preferências.
  Future<void> wipe() async {
    await _db.transaction((txn) async {
      await txn.delete('entries');
      await txn.delete('categories');
      await txn.delete('groups');
      await txn.delete('settings');
    });
  }
}
