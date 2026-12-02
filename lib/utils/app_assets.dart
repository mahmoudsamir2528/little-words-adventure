import 'dart:async';

import 'package:flutter/widgets.dart';

import 'constants.dart';

/// Central list of bundled visual/audio assets.
///
/// Keeping the manifest in one place lets tests verify that every
/// referenced file exists and is declared in `pubspec.yaml`, and lets
/// the splash/home screens warm the image cache without duplicating
/// path lists. All of these are local assets: the app has no network
/// image, audio, or font dependencies.
class AppAssets {
  AppAssets._();

  static const List<String> mascotImages = <String>[
    AppConstants.mascotHappy,
    AppConstants.mascotCheer,
    AppConstants.mascotCurious,
    AppConstants.mascotEncourage,
  ];

  static const Map<String, String> islandImages = <String, String>{
    AppConstants.gameAbc: 'assets/images/islands/island_lagoon.png',
    AppConstants.gameWords: 'assets/images/islands/island_woods.png',
    AppConstants.gameListen: 'assets/images/islands/island_lake.png',
    AppConstants.gameDiscovery: 'assets/images/islands/island_cove.png',
  };

  static const List<String> wordImages = <String>[
    'assets/images/words/apple.png',
    'assets/images/words/banana.png',
    'assets/images/words/cat.png',
    'assets/images/words/dog.png',
    'assets/images/words/fish.png',
    'assets/images/words/grapes.png',
    'assets/images/words/lion.png',
    'assets/images/words/mango.png',
    'assets/images/words/orange.png',
    'assets/images/words/pig.png',
    'assets/images/words/rabbit.png',
    'assets/images/words/strawberry.png',
    'assets/images/words/tiger.png',
    'assets/images/words/whale.png',
  ];

  static const List<String> stickerImages = <String>[
    'assets/images/stickers/sticker_sun.png',
    'assets/images/stickers/sticker_rainbow.png',
    'assets/images/stickers/sticker_starfish.png',
    'assets/images/stickers/sticker_rocket.png',
    'assets/images/stickers/sticker_crown.png',
    'assets/images/stickers/sticker_heart.png',
  ];

  /// Paths as understood by audioplayers' AssetSource/AudioCache,
  /// relative to the Flutter `assets/` directory.
  static const List<String> sfx = <String>[
    AppConstants.sfxPop,
    AppConstants.sfxStar,
    AppConstants.sfxCheer,
  ];

  static List<String> get allImages => <String>[
    ...mascotImages,
    ...islandImages.values,
    ...wordImages,
    ...stickerImages,
  ];
}

/// Best-effort image-cache warming.
///
/// Precaching is deliberately fire-and-forget from the caller's point
/// of view: a missing/corrupt asset falls back in the UI and must
/// never delay or break startup/play.
class AppAssetPreloader {
  AppAssetPreloader._();

  static bool _keyImagesStarted = false;
  static bool _secondaryImagesStarted = false;

  /// Finn + island art used by splash/home and the first navigation.
  static void precacheKeyImages(BuildContext context) {
    if (_keyImagesStarted) return;
    _keyImagesStarted = true;
    unawaited(
      _precache(context, <String>[
        ...AppAssets.mascotImages,
        ...AppAssets.islandImages.values,
      ]),
    );
  }

  /// Word/sticker art warmed once the home screen is visible.
  static void precacheSecondaryImages(BuildContext context) {
    if (_secondaryImagesStarted) return;
    _secondaryImagesStarted = true;
    unawaited(
      _precache(context, <String>[
        ...AppAssets.wordImages,
        ...AppAssets.stickerImages,
      ]),
    );
  }

  static Future<void> _precache(
    BuildContext context,
    List<String> paths,
  ) async {
    for (final String path in paths) {
      if (!context.mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // SoftIllustration/MascotWidget provide visual fallbacks.
      }
    }
  }
}
