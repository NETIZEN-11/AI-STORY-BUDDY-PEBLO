import 'package:flutter/foundation.dart';

/// Pluggable destination for production crash reports.
///
/// Inject a real reporter (Crashlytics / Sentry / OpenTelemetry) by
/// passing a function via [AppLogger.bindReporter]. The default reporter
/// is a no-op so the app remains self-contained.
typedef AppReporter = void Function(
  String message,
  Object? error,
  StackTrace? stackTrace,
);

/// Tiny structured logger used in place of ad-hoc `debugPrint` calls.
///
/// Centralizing the call site lets us swap in a real telemetry sink
/// without touching every file. In `kDebugMode` we still print to the
/// console so dev workflow is unchanged.
class AppLogger {
  AppLogger._();

  static AppReporter _reporter = (_, __, ___) {};

  /// Bind a production crash reporter (e.g. Crashlytics). Safe to call
  /// once at app startup before any logging happens.
  static void bindReporter(AppReporter reporter) {
    _reporter = reporter;
  }

  static void info(String tag, String message) =>
      _log('INFO', tag, message, null, null);

  static void warn(String tag, String message, [Object? error]) =>
      _log('WARN', tag, message, error, null);

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? st,
  ]) =>
      _log('ERROR', tag, message, error, st);

  static void _log(
    String level,
    String tag,
    String message,
    Object? error,
    StackTrace? st,
  ) {
    final ts = DateTime.now().toIso8601String();
    final line = '[$ts][$level][$tag] $message'
        '${error != null ? ' err=$error' : ''}'
        '${st != null ? '\n$st' : ''}';
    if (kDebugMode) {
      // ignore: avoid_print
      debugPrint(line);
    }
    // Ship ERROR-level events to the bound production reporter so they
    // survive the release build where debugPrint is suppressed.
    if (level == 'ERROR') {
      try {
        _reporter('[$tag] $message', error, st);
      } catch (_) {
        // Never let a bad reporter take down the app.
      }
    }
  }
}