import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/logging/app_logger.dart';
import 'core/storage/locale_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/story_buddy/presentation/providers/locale_provider.dart';
import 'features/story_buddy/presentation/screens/story_screen.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // BUG-013 / HC-10 fix: initialize the persistent log sink before
  // anything else logs so we never lose the very first errors.
  await AppLogger.init();
  // BUG-044 fix: await so the orientation lock is applied before the
  // first frame — prevents a brief rotation flash on iPad.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // BUG-ERROR-FALLBACK fix: replace the framework's red ErrorWidget
  // with a kid-friendly fallback so a build-time exception in a child
  // app doesn't show the "Yikes!" red screen to a child user.
  ErrorWidget.builder = (FlutterErrorDetails details) {
    AppLogger.error(
      'FlutterError',
      'ErrorWidget: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
    return Container(
      color: const Color(0xFF1F1B3A),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: const Text(
        'Something went wrong. Tap to retry.',
        style: TextStyle(color: Colors.white, fontSize: 16),
        textAlign: TextAlign.center,
      ),
    );
  };
  // BUG-ERROR-FALLBACK fix: route framework errors to the persistent
  // log so they can be replayed in production diagnostics. Without
  // this hook, every layout overflow / assertion goes to stdout only.
  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.error(
      'FlutterError',
      details.exceptionAsString(),
      details.exception,
      details.stack,
    );
  };
  // Production crash-reporter seam. Replace the no-op default with
  // Crashlytics / Sentry / OpenTelemetry at deploy time. ERROR-level
  // events still flow to the persistent log file even with the default
  // no-op reporter.
  AppLogger.bindReporter((message, error, stackTrace) {
    // Intentionally empty in the open-source scaffold. A real app would
    // call `FirebaseCrashlytics.instance.recordError(error, stackTrace,
    // reason: message)` here.
  });

  // LOCALE-009 fix: pre-warm SharedPreferences on the main isolate so
  // `initialLocaleProvider` can resolve synchronously on its first read.
  // Without this, the picker would flash English for one frame while
  // the disk read races to completion.
  final prefs = await SharedPreferences.getInstance();
  final localeStorage = LocaleStorage(prefs);

  // BUG-035 fix: cap the system text-scaling factor so parents / kids
  // with very large accessibility text don't see RenderFlex overflows.
  // The 5-10 audience can read at 1.0×-1.3× comfortably; above that the
  // layout tightens.
  runApp(ProviderScope(
    overrides: [
      // Inject the eagerly-loaded storage so the locale provider can
      // resolve the initial language without another async hop.
      initialLocaleProvider.overrideWith(
        (ref) async => _resolveInitialLocale(localeStorage),
      ),
    ],
    child: const _TextScaleClamp(child: PebloStoryBuddyApp()),
  ));
}

/// Mirrors [initialLocaleProvider]'s resolution rules, but uses the
/// already-loaded [LocaleStorage] instance so we don't re-open
/// SharedPreferences during the override.
Locale _resolveInitialLocale(LocaleStorage storage) {
  final saved = storage.read();
  if (saved != null) return Locale(saved);

  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  final deviceCode = dispatcher.locale.languageCode;
  if (kSupportedPickerLanguageCodes.contains(deviceCode)) {
    return Locale(deviceCode);
  }
  return const Locale('en');
}

class _TextScaleClamp extends StatelessWidget {
  const _TextScaleClamp({required this.child});
  final Widget child;

  static const double _maxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(
        textScaler: mq.textScaler.clamp(
          minScaleFactor: 0.9,
          maxScaleFactor: _maxScale,
        ),
      ),
      child: child,
    );
  }
}

class PebloStoryBuddyApp extends ConsumerWidget {
  const PebloStoryBuddyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // LOCALE-010 fix: bind the MaterialApp's locale to the reactive
    // controller so the in-app picker (or any future locale change)
    // rebuilds every AppLocalizations consumer without a restart.
    final locale = ref.watch(localeControllerProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      // BUG-032 fix: respect the system theme (important for the
      // bedtime-story use case where parents set phones to dark).
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const StoryScreen(),
    );
  }
}
