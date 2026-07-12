import 'package:flutter/material.dart';
import 'i18n/app_controller.dart';
import 'screens/products_screen.dart';
import 'screens/today_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  ThemeData _theme(Color seedColor, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.app;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: controller.t('app.title'),
          debugShowCheckedModeBanner: false,
          themeMode: controller.themeMode,
          theme: _theme(controller.accentColor, Brightness.light),
          darkTheme: _theme(controller.accentColor, Brightness.dark),
          home: const HomeRoot(),
        );
      },
    );
  }
}

class HomeRoot extends StatefulWidget {
  const HomeRoot({super.key});

  @override
  State<HomeRoot> createState() => _HomeRootState();
}

class _HomeRootState extends State<HomeRoot> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [TodayScreen(), ProductsScreen()];

    return Scaffold(
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today),
            label: context.t('nav.today'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu),
            label: context.t('nav.products'),
          ),
        ],
      ),
    );
  }
}
