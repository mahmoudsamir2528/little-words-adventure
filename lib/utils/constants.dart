/// App-wide constants for Little Words Adventure.
class AppConstants {
  AppConstants._();

  static const String appName = 'Little Words Adventure';
  static const String packageName = 'com.littlewords.adventure';
  static const String appVersion = '0.1.0';

  /// Minimum touch target size (dp) for child-facing controls.
  static const double minTouchTarget = 72.0;

  /// Game ids used across data, progress, and navigation.
  static const String gameAbc = 'abc';
  static const String gameWords = 'words';
  static const String gameListen = 'listen';
  static const String gameDiscovery = 'discovery';

  /// Mascot asset paths.
  static const String mascotHappy = 'assets/images/mascot/finn_happy.png';
  static const String mascotCheer = 'assets/images/mascot/finn_cheer.png';
  static const String mascotCurious = 'assets/images/mascot/finn_curious.png';
  static const String mascotEncourage =
      'assets/images/mascot/finn_encourage.png';

  /// SFX asset paths.
  static const String sfxPop = 'audio/sfx/pop.mp3';
  static const String sfxStar = 'audio/sfx/star.mp3';
  static const String sfxCheer = 'audio/sfx/cheer.mp3';

  /// Short, warm praise phrases (spoken by Finn / shown after success).
  static const List<String> praisePhrases = [
    'Great job!',
    'Well done!',
    'You did it!',
    'Awesome!',
    'Super!',
  ];

  /// Greeting phrases Finn says on the home screen.
  static const List<String> greetings = [
    "Hi! I'm Finn! Let's play!",
    "Let's learn some words!",
    "Pick an island, let's go!",
  ];
}
