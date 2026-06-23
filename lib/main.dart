import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/logging/app_logger.dart';
import 'core/theme/app_theme.dart';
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
  // Production crash-reporter seam. Replace the no-op default with
  // Crashlytics / Sentry / OpenTelemetry at deploy time. ERROR-level
  // events still flow to the persistent log file even with the default
  // no-op reporter.
  AppLogger.bindReporter((message, error, stackTrace) {
    // Intentionally empty in the open-source scaffold. A real app would
    // call `FirebaseCrashlytics.instance.recordError(error, stackTrace,
    // reason: message)` here.
  });

  // BUG-035 fix: cap the system text-scaling factor so parents / kids
  // with very large accessibility text don't see RenderFlex overflows.
  // The 5-10 audience can read at 1.0×-1.3× comfortably; above that the
  // layout tightens.
  runApp(const ProviderScope(
    child: _TextScaleClamp(child: PebloStoryBuddyApp()),
  ));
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

class PebloStoryBuddyApp extends StatelessWidget {
  const PebloStoryBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      // BUG-032 fix: respect the system theme (important for the
      // bedtime-story use case where parents set phones to dark).
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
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
