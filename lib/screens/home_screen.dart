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
import '../widgets/page_transitions.dart';
import '../widgets/progress_bar.dart';
import '../widgets/world_decor.dart';
import 'abc_playground.dart';
import 'color_cove.dart';
import 'listening_lake.dart';
import 'parents_screen.dart';
import 'sticker_book.dart';
import 'words_world.dart';

/// The world map — the app's home screen.
///
/// Four island cards (the mini-games), Finn the Fox greeting the child,
/// a star progress bar, the Sticker Book, and the Grown-Ups Corner
/// (press-and-hold gate). All four games are playable (Step 2c).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Index into AppConstants.greetings (and the parallel Arabic list).
  // The bubble shows Arabic when the parent enables it; Finn's voice
  // always speaks the English line, so learning stays in English.
  int _greetingIndex = 0;
  bool _greeted = false;

  @override
  void initState() {
    super.initState();
    // Finn says hello shortly after the home screen appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted || _greeted) return;
        _greeted = true;
        context.read<AudioService>().speak(
          AppConstants.greetings[_greetingIndex],
        );
      });
    });
  }

  void _onFinnTap() {
    final int next = Random().nextInt(AppConstants.greetings.length);
    setState(() => _greetingIndex = next);
    final AudioService audio = context.read<AudioService>();
    audio.playPop();
    audio.speak(AppConstants.greetings[next]);
  }

  void _onIslandTap(_Island island) {
    final AudioService audio = context.read<AudioService>();
    final bool calm = context.read<SettingsService>().calmMode;
    audio.playPop();
    if (island.id == AppConstants.gameAbc) {
      Navigator.of(context).push(
        GentlePageRoute<void>(page: const AbcPlaygroundScreen(), calm: calm),
      );
      return;
    }
    if (island.id == AppConstants.gameWords) {
      Navigator.of(
        context,
      ).push(GentlePageRoute<void>(page: const WordsWorldScreen(), calm: calm));
      return;
    }
    if (island.id == AppConstants.gameListen) {
      Navigator.of(context).push(
        GentlePageRoute<void>(page: const ListeningLakeScreen(), calm: calm),
      );
      return;
    }
    if (island.id == AppConstants.gameDiscovery) {
      Navigator.of(
        context,
      ).push(GentlePageRoute<void>(page: const ColorCoveScreen(), calm: calm));
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final int totalStars = context.watch<ProgressService>().totalStars;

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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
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
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              // Exact two-row geometry: the card height is
                              // derived from the space actually available,
                              // with a floor that keeps the circular icon,
                              // title, and subtitle slots from overlapping.
                              // Very short windows can scroll rather than
                              // squeezing or clipping the cards.
                              final double cardExtent =
                                  ((constraints.maxHeight - 14) / 2)
                                      .clamp(140.0, 188.0)
                                      .toDouble();
                              final double iconSize = (cardExtent - 78)
                                  .clamp(58.0, 88.0)
                                  .toDouble();
                              final bool fits =
                                  (cardExtent * 2) + 14 <=
                                  constraints.maxHeight;
                              return GridView.count(
                                crossAxisCount: 2,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                mainAxisExtent: cardExtent,
                                physics: fits
                                    ? const NeverScrollableScrollPhysics()
                                    : const ClampingScrollPhysics(),
                                children: _islands
                                    .map(
                                      (island) => _IslandCard(
                                        island: island,
                                        calm: calm,
                                        iconSize: iconSize,
                                        onTap: () => _onIslandTap(island),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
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
                                    GentlePageRoute<void>(
                                      page: const StickerBookScreen(),
                                      calm: calm,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            _HoldToOpenButton(
                              onOpen: () {
                                Navigator.of(context).push(
                                  GentlePageRoute<void>(
                                    page: const ParentsScreen(),
                                    calm: calm,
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
            child: Text(AppConstants.appName, style: AppTextStyles.appTitle),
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
            icon: calm ? Icons.nightlight_round : Icons.wb_sunny_rounded,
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
    final bool greetingArabic = context.watch<SettingsService>().greetingArabic;
    final String greeting = greetingArabic
        ? AppConstants.greetingsAr[_greetingIndex]
        : AppConstants.greetings[_greetingIndex];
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
              child: Text(greeting, style: AppTextStyles.speechBubble),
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
    required this.iconSize,
    required this.onTap,
  });

  final _Island island;
  final bool calm;
  final double iconSize;
  final VoidCallback onTap;

  @override
  State<_IslandCard> createState() => _IslandCardState();
}

class _IslandCardState extends State<_IslandCard> {
  double _scale = 1.0;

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
          width: double.infinity,
          height: double.infinity,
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: widget.iconSize,
                  child: Center(
                    child: IslandHeroBanner(
                      islandId: widget.island.id,
                      baseColor: base,
                      height: widget.iconSize,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 30,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Text(
                        widget.island.title,
                        style: AppTextStyles.islandTitle.copyWith(
                          height: 1.0,
                          shadows: const [
                            Shadow(
                              color: Color(0x40000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 22,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Text(
                        widget.island.subtitle,
                        style: AppTextStyles.islandSubtitle.copyWith(
                          height: 1.0,
                          shadows: const [
                            Shadow(
                              color: Color(0x40000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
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
