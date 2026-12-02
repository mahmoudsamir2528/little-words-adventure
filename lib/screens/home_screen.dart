import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/big_button.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/progress_bar.dart';
import '../widgets/world_decor.dart';
import 'abc_playground.dart';
import 'parents_screen.dart';
import 'sticker_book.dart';
import 'words_world.dart';

/// The world map — the app's home screen.
///
/// Four island cards (the mini-games), Finn the Fox greeting the child,
/// a star progress bar, the Sticker Book, and the Grown-Ups Corner
/// (press-and-hold gate). Letter Lagoon and Word Woods are playable
/// (Step 2b); Listening Lake and Color Cove are still coming soon.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _greeting = AppConstants.greetings.first;
  bool _greeted = false;

  @override
  void initState() {
    super.initState();
    // Finn says hello shortly after the home screen appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted || _greeted) return;
        _greeted = true;
        context.read<AudioService>().speak(_greeting);
      });
    });
  }

  void _onFinnTap() {
    final String next = AppConstants.greetings[
        Random().nextInt(AppConstants.greetings.length)];
    setState(() => _greeting = next);
    final AudioService audio = context.read<AudioService>();
    audio.playPop();
    audio.speak(next);
  }

  void _onIslandTap(_Island island) {
    final AudioService audio = context.read<AudioService>();
    audio.playPop();
    if (island.id == AppConstants.gameAbc) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const AbcPlaygroundScreen(),
        ),
      );
      return;
    }
    if (island.id == AppConstants.gameWords) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const WordsWorldScreen(),
        ),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MascotWidget(
              expression: MascotExpression.encourage,
              size: 120,
              animate: false,
            ),
            const SizedBox(height: 16),
            Text('${island.title} is coming soon!',
                style: AppTextStyles.heading, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Finn is still building this game. Check back soon!',
              style: AppTextStyles.bodySoft,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          BigButton(
            label: 'OK',
            color: AppColors.lagoon,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final int totalStars = context.watch<ProgressService>().totalStars;

    return Scaffold(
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
            // Gentle adventure-world sky: sun, clouds and grass hills
            // painted behind the content (never interactive).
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
              child: Column(
                children: [
                  _buildHeader(context, calm),
                  const SizedBox(height: 8),
                  _buildFinnRow(calm),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: StarProgressBar(
                      stars: totalStars,
                      nextMilestone: _nextMilestone(totalStars),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 1.18,
                        physics: const NeverScrollableScrollPhysics(),
                        children: _islands
                            .map((island) => _IslandCard(
                                  island: island,
                                  calm: calm,
                                  onTap: () => _onIslandTap(island),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: BigButton(
                            label: 'My Sticker Book',
                            icon: Icons.star_rounded,
                            color: calm
                                ? AppColors.stickerOrangeCalm
                                : AppColors.stickerOrange,
                            onPressed: () {
                              context.read<AudioService>().playPop();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const StickerBookScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        _HoldToOpenButton(
                          onOpen: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ParentsScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _nextMilestone(int stars) {
    for (final int m in <int>[1, 5, 10, 20, 30, 50]) {
      if (stars < m) return m;
    }
    return 50;
  }

  Widget _buildHeader(BuildContext context, bool calm) {
    final SettingsService settings = context.read<SettingsService>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppConstants.appName,
              style: AppTextStyles.appTitle,
            ),
          ),
          _RoundIconButton(
            icon: settings.soundOn
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            onPressed: () async {
              final AudioService audio = context.read<AudioService>();
              final bool next = !settings.soundOn;
              await settings.setSoundOn(next);
              await audio.syncFromSettings(settings.settings);
            },
          ),
          const SizedBox(width: 8),
          _RoundIconButton(
            icon: calm
                ? Icons.nightlight_round
                : Icons.wb_sunny_rounded,
            onPressed: () async {
              final AudioService audio = context.read<AudioService>();
              final bool next = !calm;
              await settings.setCalmMode(next);
              await audio.syncFromSettings(settings.settings);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFinnRow(bool calm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          MascotWidget(
            expression: MascotExpression.happy,
            size: 132,
            onTap: _onFinnTap,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                _greeting,
                style: AppTextStyles.speechBubble,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Island {
  const _Island({
    required this.id,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String title;
  final String subtitle;
}

const List<_Island> _islands = [
  _Island(
    id: AppConstants.gameAbc,
    title: 'Letter Lagoon',
    subtitle: 'ABC & Phonics',
  ),
  _Island(
    id: AppConstants.gameWords,
    title: 'Word Woods',
    subtitle: 'Animals, Colors & More',
  ),
  _Island(
    id: AppConstants.gameListen,
    title: 'Listening Lake',
    subtitle: 'Listen & Tap',
  ),
  _Island(
    id: AppConstants.gameDiscovery,
    title: 'Color Cove',
    subtitle: 'Colors & Shapes',
  ),
];

class _IslandCard extends StatefulWidget {
  const _IslandCard({
    required this.island,
    required this.calm,
    required this.onTap,
  });

  final _Island island;
  final bool calm;
  final VoidCallback onTap;

  @override
  State<_IslandCard> createState() => _IslandCardState();
}

class _IslandCardState extends State<_IslandCard> {
  double _scale = 1.0;

  bool get _isLocked =>
      widget.island.id != AppConstants.gameAbc &&
      widget.island.id != AppConstants.gameWords;

  @override
  Widget build(BuildContext context) {
    final Color base = AppColors.islandColor(widget.island.id, widget.calm);
    final Color deep = Color.lerp(base, Colors.black, 0.16) ?? base;
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [base, deep],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IslandScene(
                      islandId: widget.island.id,
                      baseColor: base,
                      height: 58,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.island.title,
                      style: AppTextStyles.islandTitle.copyWith(
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      widget.island.subtitle,
                      style: AppTextStyles.islandSubtitle.copyWith(
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              if (_isLocked)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded,
                            size: 13, color: AppColors.ink),
                        SizedBox(width: 4),
                        Text(
                          'Soon',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, size: 28, color: AppColors.ink),
        onPressed: onPressed,
      ),
    );
  }
}

/// Grown-Ups Corner gate: press and hold for 1.5 seconds to open.
/// Children cannot stumble into parent settings by accident.
class _HoldToOpenButton extends StatefulWidget {
  const _HoldToOpenButton({required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<_HoldToOpenButton> createState() => _HoldToOpenButtonState();
}

class _HoldToOpenButtonState extends State<_HoldToOpenButton> {
  Timer? _timer;
  Timer? _ticker;
  double _progress = 0.0;

  void _startHold() {
    _timer?.cancel();
    _ticker?.cancel();
    final DateTime started = DateTime.now();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final double elapsed =
          DateTime.now().difference(started).inMilliseconds / 1500.0;
      if (!mounted) return;
      setState(() => _progress = elapsed.clamp(0.0, 1.0));
    });
    _timer = Timer(const Duration(milliseconds: 1500), () {
      _cancelHold();
      widget.onOpen();
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    _ticker?.cancel();
    if (mounted) setState(() => _progress = 0.0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _startHold(),
      onPointerUp: (_) => _cancelHold(),
      onPointerCancel: (_) => _cancelHold(),
      child: Container(
        width: AppConstants.minTouchTarget,
        height: AppConstants.minTouchTarget,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: CircularProgressIndicator(
                value: _progress,
                strokeWidth: 4,
                backgroundColor: AppColors.cream,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.coral,
                ),
              ),
            ),
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 22, color: AppColors.ink),
                Text('Grown-Ups', style: TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
