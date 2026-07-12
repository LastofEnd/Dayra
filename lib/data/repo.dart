import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';
import 'app_db.dart';

class Repo {
  Repo._();
  static final Repo instance = Repo._();

  Future<Database> get _db async => AppDb.instance.db;

  Future<List<Category>> getCategories() async {
    final d = await _db;
    final rows = await d.query('categories', orderBy: 'name COLLATE NOCASE');
    return rows.map(Category.fromMap).toList();
  }

  Future<Map<int, Category>> getCategoriesMap() async {
    final cats = await getCategories();
    return {for (final c in cats) c.id: c};
  }

  Future<List<Product>> getProducts({String? q, int? categoryId, bool includeArchived = false}) async {
    final d = await _db;
    final where = <String>[];
    final args = <Object?>[];

    if (!includeArchived) {
      where.add('is_archived = 0');
    }
    if (q != null && q.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${q.trim()}%');
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }

    final rows = await d.query(
      'products',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<int> upsertProduct({int? id, required String name, required double kcalPer100g, required int categoryId}) async {
    final d = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (id == null) {
      return d.insert('products', {
        'name': name.trim(),
        'kcal_per_100g': kcalPer100g,
        'category_id': categoryId,
        'is_archived': 0,
        'created_at': now,
        'updated_at': now,
      });
    } else {
      await d.update(
        'products',
        {
          'name': name.trim(),
          'kcal_per_100g': kcalPer100g,
          'category_id': categoryId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
  }

  Future<void> archiveProduct(int id) async {
    final d = await _db;
    await d.update('products', {'is_archived': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch}, where: 'id = ?', whereArgs: [id]);
  }

  Future<Settings> getSettings() async {
    final d = await _db;
    final rows = await d.query('settings', where: 'id = 1', limit: 1);
    return Settings.fromMap(rows.first);
  }

  Future<void> saveSettings(Settings s) async {
    final d = await _db;
    await d.update('settings', {...s.toMap(), 'id': 1}, where: 'id = 1');
  }

  Future<List<CategoryTarget>> getCategoryTargets() async {
    final d = await _db;
    final rows = await d.query('category_targets');
    return rows.map(CategoryTarget.fromMap).toList();
  }

  Future<void> setCategoryTarget(int categoryId, int targetGrams) async {
    final d = await _db;
    if (targetGrams <= 0) {
      await d.delete('category_targets', where: 'category_id = ?', whereArgs: [categoryId]);
      return;
    }
    await d.insert('category_targets', {'category_id': categoryId, 'target_grams': targetGrams}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> ensureDay(String day) async {
    final d = await _db;
    await d.insert(
      'day_logs',
      {'day': day, 'water_ml': 0, 'created_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<FoodEntry>> getFoodEntries(String day) async {
    final d = await _db;
    final rows = await d.rawQuery('''
      SELECT e.id, e.day, e.product_id, e.grams, e.kcal, e.ts,
             p.name AS product_name, p.category_id
      FROM food_entries e
      JOIN products p ON p.id = e.product_id
      WHERE e.day = ?
      ORDER BY e.ts DESC
    ''', [day]);
    return rows.map(FoodEntry.fromMap).toList();
  }

  Future<double> getConsumedCalories(String day) async {
    final d = await _db;
    final rows = await d.rawQuery('SELECT SUM(kcal) AS s FROM food_entries WHERE day = ?', [day]);
    final v = rows.first['s'] as num?;
    return (v ?? 0).toDouble();
  }

  Future<int> getConsumedWaterMl(String day) async {
    final d = await _db;
    final rows = await d.query('day_logs', columns: ['water_ml'], where: 'day = ?', whereArgs: [day], limit: 1);
    if (rows.isEmpty) return 0;
    return rows.first['water_ml'] as int;
  }

  Future<void> addFoodEntry({
    required String day,
    required int productId,
    required double grams,
    required double kcal,
  }) async {
    final d = await _db;
    await ensureDay(day);
    await d.insert('food_entries', {
      'day': day,
      'product_id': productId,
      'grams': grams,
      'kcal': kcal,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteFoodEntry(int id) async {
    final d = await _db;
    await d.delete('food_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addWater({
    required String day,
    required int ml,
    bool storeEntries = false,
  }) async {
    final d = await _db;
    await ensureDay(day);
    await d.rawUpdate('UPDATE day_logs SET water_ml = water_ml + ? WHERE day = ?', [ml, day]);
    if (storeEntries) {
      await d.insert('water_entries', {
        'day': day,
        'ml': ml,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<Map<int, double>> getConsumedGramsByCategory(String day) async {
    final d = await _db;
    final rows = await d.rawQuery('''
      SELECT p.category_id AS cid, SUM(e.grams) AS g
      FROM food_entries e
      JOIN products p ON p.id = e.product_id
      WHERE e.day = ?
      GROUP BY p.category_id
    ''', [day]);
    final map = <int, double>{};
    for (final r in rows) {
      map[r['cid'] as int] = ((r['g'] as num?) ?? 0).toDouble();
    }
    return map;
  }

  Future<List<DaySummary>> getHistory({int limit = 60}) async {
    final d = await _db;
    final rows = await d.rawQuery('''
      SELECT dl.day AS day,
             dl.water_ml AS water_ml,
             (SELECT SUM(kcal) FROM food_entries fe WHERE fe.day = dl.day) AS kcal
      FROM day_logs dl
      ORDER BY dl.day DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(DaySummary.fromMap).toList();
  }

  Future<void> resetAll() async {
    final d = await _db;
    await d.delete('food_entries');
    await d.delete('water_entries');
    await d.delete('day_logs');
    await d.delete('products');
    await d.delete('category_targets');
    await d.delete('categories');
    await d.delete('settings');
    await AppDb.instance.close();
    await AppDb.instance.db;
  }

  Future<Map<String, Object?>> exportBackup({required bool includeHistory}) async {
    final d = await _db;
    final categories = await d.query('categories');
    final products = await d.query('products');
    final settings = (await d.query('settings', where: 'id = 1', limit: 1)).first;
    final targets = await d.query('category_targets');

    final backup = <String, Object?>{
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories,
      'products': products,
      'settings': settings,
      'categoryTargets': targets,
    };

    if (includeHistory) {
      final dayLogs = await d.query('day_logs');
      final foodEntries = await d.query('food_entries');
      final waterEntries = await d.query('water_entries');
      backup['dayLogs'] = dayLogs;
      backup['foodEntries'] = foodEntries;
      backup['waterEntries'] = waterEntries;
    }

    return backup;
  }

  Future<void> importBackup(
    Map<String, Object?> backup, {
    required bool replaceAll,
    required String unsupportedVersionError,
  }) async {
    final d = await _db;
    final v = backup['schemaVersion'];
    if (v != 1) {
      throw Exception(unsupportedVersionError);
    }

    final categories = (backup['categories'] as List).cast<Map>().map((e) => e.cast<String, Object?>()).toList();
    final products = (backup['products'] as List).cast<Map>().map((e) => e.cast<String, Object?>()).toList();
    final settings = (backup['settings'] as Map).cast<String, Object?>();
    final targets = (backup['categoryTargets'] as List).cast<Map>().map((e) => e.cast<String, Object?>()).toList();

    final dayLogs = backup['dayLogs'];
    final foodEntries = backup['foodEntries'];
    final waterEntries = backup['waterEntries'];

    await d.transaction((tx) async {
      if (replaceAll) {
        await tx.delete('food_entries');
        await tx.delete('water_entries');
        await tx.delete('day_logs');
        await tx.delete('products');
        await tx.delete('category_targets');
        await tx.delete('categories');
        await tx.delete('settings');
      }

      final catIdMap = <int, int>{};

      for (final c in categories) {
        final oldId = c['id'] as int;
        final name = (c['name'] as String).trim();

        if (replaceAll) {
          await tx.insert('categories', {
            'id': oldId,
            'name': name,
            'is_enabled': c['is_enabled'] ?? 1,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          catIdMap[oldId] = oldId;
        } else {
          final existing = await tx.query(
            'categories',
            where: 'LOWER(name) = LOWER(?)',
            whereArgs: [name],
            limit: 1,
          );

          if (existing.isNotEmpty) {
            catIdMap[oldId] = existing.first['id'] as int;
          } else {
            final newId = await tx.insert('categories', {
              'name': name,
              'is_enabled': c['is_enabled'] ?? 1,
            }, conflictAlgorithm: ConflictAlgorithm.abort);
            catIdMap[oldId] = newId;
          }
        }
      }

      for (final p in products) {
        final mappedCategoryId = catIdMap[p['category_id'] as int] ?? (p['category_id'] as int);
        final row = Map<String, Object?>.from(p);
        row['category_id'] = mappedCategoryId;
        await tx.insert('products', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await tx.insert('settings', settings, conflictAlgorithm: ConflictAlgorithm.replace);

      for (final t in targets) {
        final mappedCategoryId = catIdMap[t['category_id'] as int] ?? (t['category_id'] as int);
        await tx.insert('category_targets', {
          'category_id': mappedCategoryId,
          'target_grams': t['target_grams'] as int,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      if (dayLogs is List && foodEntries is List && waterEntries is List) {
        for (final dl in dayLogs.cast<Map>()) {
          await tx.insert('day_logs', dl.cast<String, Object?>(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
        for (final fe in foodEntries.cast<Map>()) {
          await tx.insert('food_entries', fe.cast<String, Object?>(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
        for (final we in waterEntries.cast<Map>()) {
          await tx.insert('water_entries', we.cast<String, Object?>(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }
}
