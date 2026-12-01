/// Parent-controlled app settings, persisted locally.
///
/// Nothing here ever leaves the device.
class AppSettings {
  const AppSettings({
    this.soundOn = true,
    this.calmMode = false,
  });

  /// Global sound on/off (speech + effects).
  final bool soundOn;

  /// Calm mode: softer colours, slower animations, gentler sounds.
  final bool calmMode;

  AppSettings copyWith({bool? soundOn, bool? calmMode}) {
    return AppSettings(
      soundOn: soundOn ?? this.soundOn,
      calmMode: calmMode ?? this.calmMode,
    );
  }
}
