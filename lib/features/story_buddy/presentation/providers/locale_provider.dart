import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/storage/locale_storage.dart';

/// List of language codes the in-app picker exposes. Kept here (in
/// addition to [LocaleStorage.supportedLanguageCodes]) so the UI layer
/// doesn't need to import the storage class.
const List<String> kSupportedPickerLanguageCodes = <String>['en'];

/// Async-loaded [LocaleStorage] singleton.
///
/// Resolution order on first launch:
///   1. Value persisted via the picker (from [LocaleStorage.read]).
///   2. Device locale (only if its language code is one we support).
///   3. `en` (hard default).
///
/// `main()` overrides this with an eagerly-resolved variant so the
/// first frame is already in the chosen language — no English flash
/// before the picker takes effect.
final initialLocaleProvider = FutureProvider<Locale>((ref) async {
  LocaleStorage? storage;
  try {
    final prefs = await SharedPreferences.getInstance();
    storage = LocaleStorage(prefs);
  } catch (e) {
    AppLogger.warn(
      'LocaleProvider',
      'SharedPreferences unavailable, falling back to device locale: $e',
    );
  }

  // 1. Saved preference wins.
  final saved = storage?.read();
  if (saved != null) return Locale(saved);

  // 2. Device locale, if supported.
  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  final deviceCode = dispatcher.locale.languageCode;
  if (kSupportedPickerLanguageCodes.contains(deviceCode)) {
    return Locale(deviceCode);
  }

  // 3. Hard fallback.
  return const Locale('en');
});

/// Reactive locale state for the running app.
///
/// LOCALE-003 fix: replaces the previous `activeLocaleProvider` that
/// was a plain `Provider` reading `platformDispatcher.locale` once at
/// construction. That provider never updated when the system language
/// changed (or when our in-app picker wrote a new value), so the poem
/// stayed in English until the user fully restarted the process.
class LocaleController extends StateNotifier<Locale> {
  LocaleController(super.initial);

  /// BUG-LOCALE-WRITE-RACE fix: serialize disk writes so a rapid
  /// double-tap (Hindi then Kannada within ~50ms) doesn't race two
  /// `SharedPreferences.setString` calls. Without the queue, the
  /// final disk state depended on which write resolved last instead
  /// of tap order, so the wrong language could load on next launch.
  Future<void>? _writeQueue;

  /// Persist [locale] and notify all listeners.
  ///
  /// Safe to call without `await` from tap handlers — the picker fires
  /// it and continues immediately. Listeners (story provider, TTS, the
  /// MaterialApp) rebuild synchronously off the in-memory state change;
  /// the disk write races to completion in the background through
  /// [_writeQueue] so concurrent taps serialise in tap order.
  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode;
    if (!kSupportedPickerLanguageCodes.contains(code)) {
      AppLogger.warn(
        'LocaleController',
        'rejected unsupported locale: $code',
      );
      return;
    }
    if (state.languageCode == code) return;

    // Capture the new locale before mutating `state` so we can persist
    // using the same value the UI just committed to.
    final next = Locale(code);
    state = next;

    // BUG-LOCALE-WRITE-RACE fix: chain onto the existing write so two
    // taps serialise; the second tap's write completes after the first.
    final queued = (_writeQueue ?? Future<void>.value()).then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await LocaleStorage(prefs).write(code);
      } catch (e) {
        AppLogger.warn(
          'LocaleController',
          'failed to persist locale $code: $e',
        );
      }
    });
    _writeQueue = queued.catchError((_) {});
    return queued;
  }
}

/// The single source of truth for "which language is the UI in right
/// now". Watch this from:
///   * `MaterialApp.locale` (drives the AppLocalizations lookup)
///   * `storyProvider` (re-fetches the poem + quiz in the new language)
///   * `ttsServiceProvider` (re-applies the engine language)
///
/// While [initialLocaleProvider] is still loading, defaults to `en` so
/// the first frame isn't blocked on disk I/O.
final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale>((ref) {
  final initial = ref.watch(initialLocaleProvider).maybeWhen(
        data: (l) => l,
        orElse: () => const Locale('en'),
      );
  return LocaleController(initial);
});