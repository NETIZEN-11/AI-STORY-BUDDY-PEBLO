import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';

/// Persists the user's selected UI language across app launches.
///
/// LOCALE-001 fix: without persistence, every app start re-read
/// `platformDispatcher.locale`, which silently reverted the user's pick
/// to whatever the device happened to be set to. The picker would feel
/// broken — toggling to Hindi, killing the app, reopening, and seeing
/// English again is the exact symptom that prompted this fix.
///
/// Reads return a [Locale]? so callers can fall back to the device
/// locale on first launch (or to `en` as a hard default).
@immutable
class LocaleStorage {
  const LocaleStorage(this._prefs);

  static const String _prefsKey = 'peblo.locale.language_code';

  /// BCP-47 / language codes that the picker exposes. Keep this in
  /// sync with `AppLocalizations.supportedLocales`.
  static const List<String> supportedLanguageCodes = <String>['en'];

  final SharedPreferences _prefs;

  /// Read the persisted language code, or `null` if none was stored.
  ///
  /// Returned code is guaranteed to be one of [supportedLanguageCodes];
  /// any legacy / garbage value (e.g. older build, manual edit) is
  /// treated as "no preference" so the UI falls back to the device
  /// locale instead of throwing on an unsupported language.
  String? read() {
    try {
      final raw = _prefs.getString(_prefsKey);
      if (raw == null) return null;
      return supportedLanguageCodes.contains(raw) ? raw : null;
    } catch (e) {
      // LOCALE-002 fix: a corrupt prefs blob must not crash startup —
      // surface a log and behave as if nothing was stored.
      AppLogger.warn('LocaleStorage', 'read failed: $e');
      return null;
    }
  }

  /// Persist the language code. Pass `null` to clear the preference.
  ///
  /// No-ops silently on unknown codes; callers should validate first.
  Future<void> write(String? code) async {
    try {
      if (code == null) {
        await _prefs.remove(_prefsKey);
        return;
      }
      if (!supportedLanguageCodes.contains(code)) {
        AppLogger.warn(
          'LocaleStorage',
          'write ignored unsupported code: $code',
        );
        return;
      }
      await _prefs.setString(_prefsKey, code);
    } catch (e) {
      // LOCALE-002 fix: persistence failures (full disk, sandbox) are
      // non-fatal — the picker still works for the current session.
      AppLogger.error('LocaleStorage', 'write failed', e);
    }
  }

  /// Convenience: read returns a parsed [Locale] (or `null`).
  Locale? readLocale() {
    final code = read();
    return code == null ? null : Locale(code);
  }
}