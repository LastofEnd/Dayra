import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  final String code;
  final String name;

  const AppLanguage({required this.code, required this.name});
}

class AppAccentColor {
  final String id;
  final Color color;
  final String labelKey;

  const AppAccentColor({required this.id, required this.color, required this.labelKey});
}

class AppController extends ChangeNotifier {
  AppController._();

  static final AppController instance = AppController._();

  static const _themeKey = 'settings_theme_mode_v1';
  static const _colorKey = 'settings_accent_color_v1';
  static const _languageKey = 'settings_language_code_v1';

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.light;
  int _accentColorIndex = 3;
  String _languageCode = 'en';
  Map<String, Map<String, String>> _translations = const {};
  List<AppLanguage> _languages = const [
    AppLanguage(code: 'en', name: 'English'),
    AppLanguage(code: 'uk', name: 'Українська'),
  ];

  static const accentColors = <AppAccentColor>[
    AppAccentColor(id: 'blue', color: Color(0xFF2563EB), labelKey: 'settings.color.blue'),
    AppAccentColor(id: 'cyan', color: Color(0xFF0891B2), labelKey: 'settings.color.cyan'),
    AppAccentColor(id: 'green', color: Color(0xFF16A34A), labelKey: 'settings.color.green'),
    AppAccentColor(id: 'teal', color: Color(0xFF0F766E), labelKey: 'settings.color.teal'),
    AppAccentColor(id: 'orange', color: Color(0xFFEA580C), labelKey: 'settings.color.orange'),
    AppAccentColor(id: 'red', color: Color(0xFFDC2626), labelKey: 'settings.color.red'),
    AppAccentColor(id: 'pink', color: Color(0xFFDB2777), labelKey: 'settings.color.pink'),
    AppAccentColor(id: 'purple', color: Color(0xFF9333EA), labelKey: 'settings.color.purple'),
    AppAccentColor(id: 'indigo', color: Color(0xFF4F46E5), labelKey: 'settings.color.indigo'),
    AppAccentColor(id: 'slate', color: Color(0xFF475569), labelKey: 'settings.color.slate'),
  ];

  ThemeMode get themeMode => _themeMode;
  int get accentColorIndex => _accentColorIndex;
  Color get accentColor => accentColors[_accentColorIndex].color;
  String get languageCode => _languageCode;
  List<AppLanguage> get languages => List.unmodifiable(_languages);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _themeMode = _themeModeFromString(_prefs?.getString(_themeKey));
    _accentColorIndex = (_prefs?.getInt(_colorKey) ?? 3)
        .clamp(0, accentColors.length - 1)
        .toInt();

    await reloadTranslations();

    final storedLanguage = _prefs?.getString(_languageKey);
    _languageCode = storedLanguage != null && _translations.containsKey(storedLanguage)
        ? storedLanguage
        : 'en';

    if (!_translations.containsKey(_languageCode) && _languages.isNotEmpty) {
      _languageCode = _languages.first.code;
    }

    await _prefs?.setString(_languageKey, _languageCode);
  }

  ThemeMode _themeModeFromString(String? value) {
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  String _themeModeToString(ThemeMode mode) {
    return mode == ThemeMode.dark ? 'dark' : 'light';
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final next = mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == next) return;
    _themeMode = next;
    await _prefs?.setString(_themeKey, _themeModeToString(next));
    notifyListeners();
  }

  Future<void> setAccentColorIndex(int index) async {
    final next = index.clamp(0, accentColors.length - 1).toInt();
    if (_accentColorIndex == next) return;
    _accentColorIndex = next;
    await _prefs?.setInt(_colorKey, next);
    notifyListeners();
  }

  Future<void> setLanguageCode(String code) async {
    if (!_translations.containsKey(code) || _languageCode == code) return;
    _languageCode = code;
    await _prefs?.setString(_languageKey, code);
    notifyListeners();
  }

  Future<void> reloadTranslations() async {
    final loaded = <String, Map<String, String>>{};
    final files = <String>{};

    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      files.addAll(
        manifest.listAssets().where(
              (path) => path.startsWith('assets/i18n/') && path.endsWith('.json'),
            ),
      );
    } catch (_) {
      try {
        final rawManifest = await rootBundle.loadString('AssetManifest.json');
        final manifest = jsonDecode(rawManifest);
        if (manifest is Map) {
          files.addAll(
            manifest.keys
                .map((key) => key.toString())
                .where(
                  (path) => path.startsWith('assets/i18n/') && path.endsWith('.json'),
                ),
          );
        }
      } catch (_) {}
    }

    for (final path in files.toList()..sort()) {
      try {
        final raw = await rootBundle.loadString(path);
        final decoded = jsonDecode(raw);
        if (decoded is! Map) continue;

        final code = path.split('/').last.replaceAll('.json', '');
        loaded[code] = decoded.map<String, String>(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      } catch (_) {}
    }

    _translations = loaded;
    _languages = loaded.entries
        .map(
          (entry) => AppLanguage(
            code: entry.key,
            name: entry.value['name']?.trim().isNotEmpty == true
                ? entry.value['name']!.trim()
                : entry.key,
          ),
        )
        .toList()
      ..sort((a, b) {
        if (a.code == 'en') return -1;
        if (b.code == 'en') return 1;
        if (a.code == 'uk') return -1;
        if (b.code == 'uk') return 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    if (_languages.isEmpty) {
      _languages = const [AppLanguage(code: 'en', name: 'English')];
      _translations = const {'en': <String, String>{}};
    }
  }

  String t(String key, [Map<String, Object?> values = const {}]) {
    final active = _translations[_languageCode] ?? const <String, String>{};
    final english = _translations['en'] ?? const <String, String>{};
    var value = active[key] ?? english[key] ?? key;

    for (final entry in values.entries) {
      value = value.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return value;
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    Key? key,
    required AppController controller,
    required Widget child,
  }) : super(key: key, notifier: controller, child: child);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.notifier ?? AppController.instance;
  }
}

extension AppContextX on BuildContext {
  AppController get app => AppScope.of(this);

  String t(String key, [Map<String, Object?> values = const {}]) {
    return AppScope.of(this).t(key, values);
  }
}
