import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/logging/app_logger.dart';
import 'core/theme/app_theme.dart';
import 'features/story_buddy/presentation/screens/story_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // BUG-044 fix: await so the orientation lock is applied before the
  // first frame — prevents a brief rotation flash on iPad.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // Production crash-reporter seam. Replace the no-op default with
  // Crashlytics / Sentry / OpenTelemetry at deploy time (BUG-026).
  AppLogger.bindReporter((message, error, stackTrace) {
    // Intentionally empty in the open-source scaffold. A real app would
    // call `FirebaseCrashlytics.instance.recordError(error, stackTrace,
    // reason: message)` here.
  });
  runApp(const ProviderScope(child: PebloStoryBuddyApp()));
}

class PebloStoryBuddyApp extends StatelessWidget {
  const PebloStoryBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Peblo Story Buddy',
      debugShowCheckedModeBanner: false,
      // BUG-032 fix: respect the system theme (important for the
      // bedtime-story use case where parents set phones to dark).
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const StoryScreen(),
    );
  }
}