import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();
  Database? _db;

  Future<Database> get db async {
    final existing = _db;
    if (existing != null) return existing;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'cal_water.db');
    final database = await openDatabase(
      path,
      version: 1,
      onCreate: (d, v) async => _create(d),
    );
    await _ensureSeed(database);
    await _dedupeCategories(database);
    return database;
  }

  Future<void> _create(Database d) async {
    await d.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await d.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kcal_per_100g REAL NOT NULL,
        category_id INTEGER NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY(category_id) REFERENCES categories(id)
      )
    ''');

    await d.execute('''
      CREATE TABLE settings(
        id INTEGER PRIMARY KEY CHECK (id = 1),
        target_calories INTEGER NOT NULL,
        target_water_ml INTEGER NOT NULL,
        cal_tolerance INTEGER NOT NULL,
        cal_warning INTEGER NOT NULL,
        water_tolerance_ml INTEGER NOT NULL,
        water_warning_ml INTEGER NOT NULL
      )
    ''');

    await d.execute('''
      CREATE TABLE category_targets(
        category_id INTEGER PRIMARY KEY,
        target_grams INTEGER NOT NULL,
        FOREIGN KEY(category_id) REFERENCES categories(id)
      )
    ''');

    await d.execute('''
      CREATE TABLE day_logs(
        day TEXT PRIMARY KEY,
        water_ml INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    await d.execute('''
      CREATE TABLE food_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        day TEXT NOT NULL,
        product_id INTEGER NOT NULL,
        grams REAL NOT NULL,
        kcal REAL NOT NULL,
        ts INTEGER NOT NULL,
        FOREIGN KEY(day) REFERENCES day_logs(day)
      )
    ''');

    await d.execute('''
      CREATE TABLE water_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        day TEXT NOT NULL,
        ml INTEGER NOT NULL,
        ts INTEGER NOT NULL,
        FOREIGN KEY(day) REFERENCES day_logs(day)
      )
    ''');
  }

  Future<void> _ensureSeed(Database d) async {
    final catCount = Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM categories')) ?? 0;
    if (catCount == 0) {
      final cats = [
        'Овочі',
        'Фрукти',
        'Крупи',
        'Мʼясо',
        'Риба',
        'Молочне',
        'Солодке',
        'Напої',
        'Інше',
      ];
      for (final c in cats) {
        await d.insert('categories', {'name': c, 'is_enabled': 1});
      }
    }

    final setCount = Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM settings')) ?? 0;
    if (setCount == 0) {
      await d.insert('settings', {
        'id': 1,
        'target_calories': 2000,
        'target_water_ml': 2000,
        'cal_tolerance': 100,
        'cal_warning': 300,
        'water_tolerance_ml': 200,
        'water_warning_ml': 600,
      });
    }

    final targetsCount = Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM category_targets')) ?? 0;
    if (targetsCount == 0) {
      final cats = await d.query('categories');
      for (final c in cats) {
        final name = c['name'] as String;
        int grams = 0;
        if (name == 'Овочі') grams = 300;
        if (name == 'Фрукти') grams = 200;
        if (name == 'Крупи') grams = 200;
        if (name == 'Мʼясо') grams = 150;
        if (name == 'Риба') grams = 150;
        if (name == 'Молочне') grams = 200;
        if (grams > 0) {
          await d.insert('category_targets', {'category_id': c['id'] as int, 'target_grams': grams});
        }
      }
    }
  }

  Future<void> _dedupeCategories(Database d) async {
    final dupRows = await d.rawQuery('''
      SELECT name, MIN(id) AS keep_id
      FROM categories
      GROUP BY LOWER(name)
      HAVING COUNT(*) > 1
    ''');

    for (final r in dupRows) {
      final name = r['name'] as String;
      final keepId = r['keep_id'] as int;

      final idsRows = await d.rawQuery('''
        SELECT id FROM categories
        WHERE LOWER(name) = LOWER(?)
        AND id <> ?
      ''', [name, keepId]);

      for (final idRow in idsRows) {
        final dropId = idRow['id'] as int;

        await d.update('products', {'category_id': keepId}, where: 'category_id = ?', whereArgs: [dropId]);

        final target = await d.query('category_targets', where: 'category_id = ?', whereArgs: [dropId], limit: 1);
        if (target.isNotEmpty) {
          final keepTarget = await d.query('category_targets', where: 'category_id = ?', whereArgs: [keepId], limit: 1);
          if (keepTarget.isEmpty) {
            await d.insert('category_targets', {'category_id': keepId, 'target_grams': target.first['target_grams']});
          }
          await d.delete('category_targets', where: 'category_id = ?', whereArgs: [dropId]);
        }

        await d.delete('categories', where: 'id = ?', whereArgs: [dropId]);
      }
    }
  }

  Future<void> close() async {
    final d = _db;
    if (d != null) {
      await d.close();
      _db = null;
    }
  }
}
