import 'package:flutter/material.dart';

import 'app.dart';
import 'i18n/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppController.instance.init();

  runApp(
    AppScope(
      controller: AppController.instance,
      child: const App(),
    ),
  );
}
