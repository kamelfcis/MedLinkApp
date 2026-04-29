import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AppLocalStorage {
  AppLocalStorage(this._prefs);

  static const _onboardingCompletedKey = 'onboarding_completed';
  static const _localeCodeKey = 'locale_code';
  static const _pushNotificationsKey = 'push_notifications_enabled';
  static const _emailNotificationsKey = 'email_notifications_enabled';
  static const _biometricLoginKey = 'biometric_login_enabled';
  static const _pendingSignupMediaKey = 'pending_signup_media_json';
  final SharedPreferences _prefs;

  static Future<AppLocalStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppLocalStorage(prefs);
  }

  bool get onboardingCompleted =>
      _prefs.getBool(_onboardingCompletedKey) ?? false;

  Future<void> setOnboardingCompleted(bool value) async {
    await _prefs.setBool(_onboardingCompletedKey, value);
  }

  String get localeCode => _prefs.getString(_localeCodeKey) ?? 'en';

  Future<void> setLocaleCode(String value) async {
    await _prefs.setString(_localeCodeKey, value);
  }

  bool get pushNotificationsEnabled =>
      _prefs.getBool(_pushNotificationsKey) ?? true;

  Future<void> setPushNotificationsEnabled(bool value) async {
    await _prefs.setBool(_pushNotificationsKey, value);
  }

  bool get emailNotificationsEnabled =>
      _prefs.getBool(_emailNotificationsKey) ?? true;

  Future<void> setEmailNotificationsEnabled(bool value) async {
    await _prefs.setBool(_emailNotificationsKey, value);
  }

  bool get biometricLoginEnabled => _prefs.getBool(_biometricLoginKey) ?? false;

  Future<void> setBiometricLoginEnabled(bool value) async {
    await _prefs.setBool(_biometricLoginKey, value);
  }

  Map<String, dynamic>? get pendingSignupMedia {
    final raw = _prefs.getString(_pendingSignupMediaKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setPendingSignupMedia(Map<String, dynamic> value) async {
    await _prefs.setString(_pendingSignupMediaKey, jsonEncode(value));
  }

  Future<void> clearPendingSignupMedia() async {
    await _prefs.remove(_pendingSignupMediaKey);
  }
}
