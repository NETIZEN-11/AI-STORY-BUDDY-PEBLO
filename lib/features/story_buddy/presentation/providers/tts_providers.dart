import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/tts_service.dart';

/// Singleton TTS service for the app lifetime.
///
/// Disposed when the [ProviderScope] tears down so the underlying
/// `flutter_tts` engine is released properly.
///
/// `keepAlive` is implicit because Riverpod never auto-disposes a
/// `Provider` (only `StateNotifierProvider` / `FutureProvider`).
final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  // Hand the engine the device's primary locale so a Hindi-first phone
  // speaks Hindi instead of falling back to whatever en-US voice is
  // installed (or failing entirely). [BUG-016 fix.]
  final platformLocale = WidgetsBinding.instance.platformDispatcher.locale;
  // Fire-and-forget — we don't gate startup on this; the engine will use
  // its last-set (or default) language until the call completes.
  // BUG-046 / BUG-005 fix: the result is recorded inside TtsService so
  // any subsequent speak() awaits it before the first narration.
  // BUG-073 fix: on web, this still completes (the TtsService detects
  // the missing plugin and returns false), and the screen disables the
  // Read Me button until a real platform is selected.
  // BUG-C fix: wrap in unawaited() so the discarded Future is explicit
  // and the dart:async lint is satisfied. The IIFE return type is
  // Future<void>, not void, so the bare call site was silently swallowing
  // the Future without the lint catching it.
  unawaited(() async {
    try {
      await service.setLocale(_toBcp47(platformLocale));
    } catch (_) {
      // Already logged inside TtsService.
    }
  }());
  ref.onDispose(service.dispose);
  return service;
});

/// Convert a [Locale] into a BCP-47 tag the engine understands.
String? _toBcp47(Locale locale) {
  final country = locale.countryCode;
  if (country != null && country.isNotEmpty) {
    return '${locale.languageCode}_$country';
  }
  return locale.languageCode;
}
