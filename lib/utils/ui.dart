import 'package:flutter/material.dart';

import '../i18n/app_controller.dart';

class Ui {
  static Color statusColor({required num delta, required num tol, required num warn}) {
    final d = delta.abs();
    if (d <= tol) return Colors.green;
    if (d <= warn) return Colors.amber;
    return Colors.red;
  }

  static String statusTextCalories(
    BuildContext context, {
    required double consumed,
    required int target,
    required int tol,
  }) {
    final delta = consumed - target;
    if (delta.abs() <= tol) return context.t('status.withinTolerance');
    if (delta < 0) {
      return context.t('status.caloriesRemaining', {'value': delta.abs().round()});
    }
    return context.t('status.caloriesOver', {'value': delta.round()});
  }

  static String statusTextWater(
    BuildContext context, {
    required int consumedMl,
    required int targetMl,
    required int tolMl,
  }) {
    final delta = consumedMl - targetMl;
    if (delta.abs() <= tolMl) return context.t('status.withinTolerance');
    final liters = (delta.abs() / 1000.0).toStringAsFixed(2);
    if (delta < 0) return context.t('status.waterRemaining', {'value': liters});
    return context.t('status.waterOver', {'value': liters});
  }
}
