import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/main_shell.dart';
import 'theme.dart';

void main() {
  runApp(const YuikalApp());
}

class YuikalApp extends StatelessWidget {
  const YuikalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YUIKAL',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Keeps the layout tidy when the phone uses very large text.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: child!,
        ),
      ),
      home: const MainShell(),
    );
  }
}
