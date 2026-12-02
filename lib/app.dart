import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/splash_screen.dart';
import 'services/progress/settings_service.dart';
import 'utils/app_colors.dart';
import 'utils/constants.dart';

/// Root widget. The theme follows the calm-mode setting so the whole
/// app softens the moment a parent turns calm mode on.
class LittleWordsApp extends StatelessWidget {
  const LittleWordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: calm ? AppColors.calmSunny : AppColors.sunny,
        ),
        scaffoldBackgroundColor: calm ? AppColors.calmCream : AppColors.cream,
        canvasColor: calm ? AppColors.calmCream : AppColors.cream,
        appBarTheme: AppBarTheme(
          backgroundColor: calm ? AppColors.calmSunny : AppColors.sunny,
          foregroundColor: AppColors.ink,
          elevation: 0,
          centerTitle: true,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.ink,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      // Paint cream behind the Navigator itself. Even while a route
      // is fading (including swipe/back-pop), there is never a
      // white/gray frame for the transition to reveal.
      builder: (context, child) => ColoredBox(
        color: calm ? AppColors.calmCream : AppColors.cream,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const SplashScreen(),
    );
  }
}
