import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';
import '../utils/app_assets.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/page_transitions.dart';
import '../widgets/world_decor.dart';
import 'home_screen.dart';

/// A brief, cheerful opening screen.
///
/// The native launch background and this screen share the same cream
/// base, then Finn and the title settle in gently before a soft fade
/// to the home map. Calm Mode keeps Finn almost still and uses the slower
/// end of the same short timing window.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    final bool calm = context.read<SettingsService>().calmMode;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: calm ? 1000 : 650),
    );
    if (calm) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
    _timer = Timer(Duration(milliseconds: calm ? 1900 : 1450), _goHome);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppAssetPreloader.precacheKeyImages(context);
    });
  }

  void _goHome() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final bool calm = context.read<SettingsService>().calmMode;
    Navigator.of(context).pushReplacement(
      GentlePageRoute<void>(page: const HomeScreen(), calm: calm),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final CurvedAnimation curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.backgroundGradient(calm),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(child: HomeSkyDecor(calm: calm)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 120,
              child: IgnorePointer(child: HomeHillsDecor(calm: calm)),
            ),
            SafeArea(
              child: Center(
                child: FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: calm ? 0.997 : 0.96,
                      end: 1.0,
                    ).animate(curved),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MascotWidget(
                            expression: MascotExpression.happy,
                            size: 216,
                            motion: MascotMotion.greeting,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            AppConstants.appName,
                            style: AppTextStyles.appTitle.copyWith(
                              fontSize: 36,
                              height: 1.08,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card(calm)
                                  .withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.07),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              'Listen • Play • Learn',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
