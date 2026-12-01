import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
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
        scaffoldBackgroundColor:
            calm ? AppColors.calmCream : AppColors.cream,
        appBarTheme: AppBarTheme(
          backgroundColor: calm ? AppColors.calmSunny : AppColors.sunny,
          foregroundColor: AppColors.ink,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
