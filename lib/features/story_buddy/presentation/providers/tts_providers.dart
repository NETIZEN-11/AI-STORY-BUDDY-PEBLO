import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/tts_service.dart';

/// Singleton TTS service for the app lifetime.
///
/// Disposed when the [ProviderScope] tears down so the underlying
/// `flutter_tts` engine is released properly.
final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  // Hand the engine the device's primary locale so a Hindi-first phone
  // speaks Hindi instead of falling back to whatever en-US voice is
  // installed (or failing entirely). [BUG-016 fix.]
  final platformLocale = WidgetsBinding.instance.platformDispatcher.locale;
  // Fire-and-forget — we don't gate startup on this; the engine will use
  // its last-set (or default) language until the call completes.
  () async {
    try {
      await service.ready;
      await service.setLocale(_toBcp47(platformLocale));
    } catch (_) {
      // The service will fall back to the platform default — no crash.
    }
  }();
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