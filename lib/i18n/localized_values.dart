import 'package:flutter/material.dart';

import 'app_controller.dart';

String _normalizedCategoryValue(String source) {
  return source
      .toLowerCase()
      .replaceAll('’', 'ʼ')
      .replaceAll("'", 'ʼ')
      .trim();
}

String localizedCategoryName(BuildContext context, String source) {
  final normalized = _normalizedCategoryValue(source);
  if (normalized.contains('овоч') || normalized.contains('vegetable')) {
    return context.t('category.vegetables');
  }
  if (normalized.contains('фрукт') || normalized.contains('fruit')) {
    return context.t('category.fruits');
  }
  if (normalized.contains('круп') || normalized.contains('зерн') || normalized.contains('grain')) {
    return context.t('category.grains');
  }
  if (normalized.contains('мʼяс') || normalized.contains('meat')) {
    return context.t('category.meat');
  }
  if (normalized.contains('риб') || normalized.contains('fish')) {
    return context.t('category.fish');
  }
  if (normalized.contains('молоч') || normalized.contains('dairy')) {
    return context.t('category.dairy');
  }
  if (normalized.contains('солод') || normalized.contains('sweet')) {
    return context.t('category.sweets');
  }
  if (normalized.contains('нап') || normalized.contains('drink') || normalized.contains('beverage')) {
    return context.t('category.drinks');
  }
  if (normalized.contains('інше') || normalized.contains('other')) {
    return context.t('category.other');
  }
  return source;
}

String categoryEmoji(String source) {
  final normalized = _normalizedCategoryValue(source);
  if (normalized.contains('овоч') || normalized.contains('vegetable')) return '🥦';
  if (normalized.contains('фрукт') || normalized.contains('fruit')) return '🍎';
  if (normalized.contains('круп') || normalized.contains('зерн') || normalized.contains('grain')) return '🌾';
  if (normalized.contains('мʼяс') || normalized.contains('meat')) return '🍗';
  if (normalized.contains('риб') || normalized.contains('fish')) return '🐟';
  if (normalized.contains('молоч') || normalized.contains('dairy')) return '🥛';
  if (normalized.contains('солод') || normalized.contains('sweet')) return '🍫';
  if (normalized.contains('нап') || normalized.contains('drink') || normalized.contains('beverage')) return '🥤';
  if (normalized.contains('інше') || normalized.contains('other')) return '🍽️';
  return '🍽️';
}
