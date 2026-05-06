import 'package:flutter/material.dart';

import 'player/micro_drama_feed_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MicroDramaPlayerApp());
}

class MicroDramaPlayerApp extends StatelessWidget {
  const MicroDramaPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFFB388FF), brightness: Brightness.dark);

    return MaterialApp(
      title: 'Micro-Drama Player',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.black,
        snackBarTheme: SnackBarThemeData(
          backgroundColor: scheme.inverseSurface.withValues(alpha: 0.92),
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const MicroDramaFeedScreen(),
    );
  }
}
