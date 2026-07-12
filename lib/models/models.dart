class Category {
  final int id;
  final String name;
  final bool isEnabled;

  const Category({required this.id, required this.name, required this.isEnabled});

  Category copyWith({int? id, String? name, bool? isEnabled}) => Category(
        id: id ?? this.id,
        name: name ?? this.name,
        isEnabled: isEnabled ?? this.isEnabled,
      );

  static Category fromMap(Map<String, Object?> m) => Category(
        id: (m['id'] as int),
        name: (m['name'] as String),
        isEnabled: (m['is_enabled'] as int) == 1,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'is_enabled': isEnabled ? 1 : 0,
      };
}

class Product {
  final int id;
  final String name;
  final double kcalPer100g;
  final int categoryId;
  final bool isArchived;

  const Product({
    required this.id,
    required this.name,
    required this.kcalPer100g,
    required this.categoryId,
    required this.isArchived,
  });

  Product copyWith({
    int? id,
    String? name,
    double? kcalPer100g,
    int? categoryId,
    bool? isArchived,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        kcalPer100g: kcalPer100g ?? this.kcalPer100g,
        categoryId: categoryId ?? this.categoryId,
        isArchived: isArchived ?? this.isArchived,
      );

  static Product fromMap(Map<String, Object?> m) => Product(
        id: m['id'] as int,
        name: m['name'] as String,
        kcalPer100g: (m['kcal_per_100g'] as num).toDouble(),
        categoryId: m['category_id'] as int,
        isArchived: (m['is_archived'] as int) == 1,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'kcal_per_100g': kcalPer100g,
        'category_id': categoryId,
        'is_archived': isArchived ? 1 : 0,
      };
}

class Settings {
  final int targetCalories;
  final int targetWaterMl;
  final int calTolerance;
  final int calWarning;
  final int waterToleranceMl;
  final int waterWarningMl;

  const Settings({
    required this.targetCalories,
    required this.targetWaterMl,
    required this.calTolerance,
    required this.calWarning,
    required this.waterToleranceMl,
    required this.waterWarningMl,
  });

  Settings copyWith({
    int? targetCalories,
    int? targetWaterMl,
    int? calTolerance,
    int? calWarning,
    int? waterToleranceMl,
    int? waterWarningMl,
  }) =>
      Settings(
        targetCalories: targetCalories ?? this.targetCalories,
        targetWaterMl: targetWaterMl ?? this.targetWaterMl,
        calTolerance: calTolerance ?? this.calTolerance,
        calWarning: calWarning ?? this.calWarning,
        waterToleranceMl: waterToleranceMl ?? this.waterToleranceMl,
        waterWarningMl: waterWarningMl ?? this.waterWarningMl,
      );

  static Settings defaults() => const Settings(
        targetCalories: 2000,
        targetWaterMl: 2000,
        calTolerance: 100,
        calWarning: 300,
        waterToleranceMl: 200,
        waterWarningMl: 600,
      );

  static Settings fromMap(Map<String, Object?> m) => Settings(
        targetCalories: m['target_calories'] as int,
        targetWaterMl: m['target_water_ml'] as int,
        calTolerance: m['cal_tolerance'] as int,
        calWarning: m['cal_warning'] as int,
        waterToleranceMl: m['water_tolerance_ml'] as int,
        waterWarningMl: m['water_warning_ml'] as int,
      );

  Map<String, Object?> toMap() => {
        'target_calories': targetCalories,
        'target_water_ml': targetWaterMl,
        'cal_tolerance': calTolerance,
        'cal_warning': calWarning,
        'water_tolerance_ml': waterToleranceMl,
        'water_warning_ml': waterWarningMl,
      };
}

class CategoryTarget {
  final int categoryId;
  final int targetGrams;

  const CategoryTarget({required this.categoryId, required this.targetGrams});

  static CategoryTarget fromMap(Map<String, Object?> m) => CategoryTarget(
        categoryId: m['category_id'] as int,
        targetGrams: m['target_grams'] as int,
      );

  Map<String, Object?> toMap() => {
        'category_id': categoryId,
        'target_grams': targetGrams,
      };
}

class FoodEntry {
  final int id;
  final String day;
  final int productId;
  final String productName;
  final int categoryId;
  final double grams;
  final double kcal;
  final int ts;

  const FoodEntry({
    required this.id,
    required this.day,
    required this.productId,
    required this.productName,
    required this.categoryId,
    required this.grams,
    required this.kcal,
    required this.ts,
  });

  static FoodEntry fromMap(Map<String, Object?> m) => FoodEntry(
        id: m['id'] as int,
        day: m['day'] as String,
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        categoryId: m['category_id'] as int,
        grams: (m['grams'] as num).toDouble(),
        kcal: (m['kcal'] as num).toDouble(),
        ts: m['ts'] as int,
      );
}

class DaySummary {
  final String day;
  final double kcal;
  final int waterMl;

  const DaySummary({required this.day, required this.kcal, required this.waterMl});

  static DaySummary fromMap(Map<String, Object?> m) => DaySummary(
        day: m['day'] as String,
        kcal: (m['kcal'] as num?)?.toDouble() ?? 0.0,
        waterMl: (m['water_ml'] as int?) ?? 0,
      );
}
