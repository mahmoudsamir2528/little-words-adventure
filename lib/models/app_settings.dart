/// Parent-controlled app settings, persisted locally.
///
/// Nothing here ever leaves the device.
class AppSettings {
  const AppSettings({
    this.soundOn = true,
    this.calmMode = false,
    this.greetingArabic = false,
  });

  /// Global sound on/off (speech + effects).
  final bool soundOn;

  /// Calm mode: softer colours, slower animations, gentler sounds.
  final bool calmMode;

  /// Home greeting bubble in Arabic (text only — Finn's voice stays
  /// in English so the learning never switches language).
  final bool greetingArabic;

  AppSettings copyWith({
    bool? soundOn,
    bool? calmMode,
    bool? greetingArabic,
  }) {
    return AppSettings(
      soundOn: soundOn ?? this.soundOn,
      calmMode: calmMode ?? this.calmMode,
      greetingArabic: greetingArabic ?? this.greetingArabic,
    );
  }
}
