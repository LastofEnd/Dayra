import 'package:intl/intl.dart';

class Fmt {
  static final _date = DateFormat('yyyy-MM-dd');
  static final _dayTitle = DateFormat('dd.MM.yyyy');

  static String dayKey(DateTime dt) => _date.format(DateTime(dt.year, dt.month, dt.day));
  static String dayTitle(DateTime dt) => _dayTitle.format(DateTime(dt.year, dt.month, dt.day));

  static String kcal(double v) => v.toStringAsFixed(0);
  static String grams(double v) {
    if (v % 1 == 0) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1);
  }

  static String litersFromMl(int ml) => (ml / 1000.0).toStringAsFixed(2);
}
