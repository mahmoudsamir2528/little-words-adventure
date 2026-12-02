import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_settings.dart';

/// Persists parent-controlled settings locally.
///
/// Keys are namespaced with `lwa_` and never leave the device.
/// No accounts, no analytics, no cloud sync.
class SettingsService extends ChangeNotifier {
  static const String _keySoundOn = 'lwa_sound_on';
  static const String _keyCalmMode = 'lwa_calm_mode';
  static const String _keyGreetingArabic = 'lwa_greeting_arabic';

  AppSettings _settings = const AppSettings();
  SharedPreferences? _prefs;

  AppSettings get settings => _settings;
  bool get soundOn => _settings.soundOn;
  bool get calmMode => _settings.calmMode;
  bool get greetingArabic => _settings.greetingArabic;

  /// Load persisted settings (defaults: sound on, calm mode off,
  /// English greeting).
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _settings = AppSettings(
      soundOn: _prefs!.getBool(_keySoundOn) ?? true,
      calmMode: _prefs!.getBool(_keyCalmMode) ?? false,
      greetingArabic: _prefs!.getBool(_keyGreetingArabic) ?? false,
    );
    notifyListeners();
  }

  Future<void> setSoundOn(bool value) async {
    _settings = _settings.copyWith(soundOn: value);
    await _prefs?.setBool(_keySoundOn, value);
    notifyListeners();
  }

  Future<void> setCalmMode(bool value) async {
    _settings = _settings.copyWith(calmMode: value);
    await _prefs?.setBool(_keyCalmMode, value);
    notifyListeners();
  }

  Future<void> setGreetingArabic(bool value) async {
    _settings = _settings.copyWith(greetingArabic: value);
    await _prefs?.setBool(_keyGreetingArabic, value);
    notifyListeners();
  }
}
