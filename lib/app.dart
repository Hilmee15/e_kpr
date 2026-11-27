import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'features/auth/splash.dart';

class EkprApp extends StatelessWidget {
  const EkprApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-KPR',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashScreen(),
    );
  }
}
