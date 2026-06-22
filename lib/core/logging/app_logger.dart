import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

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
///
/// BUG-013 / HC-10 fix: in addition to the in-memory reporter, ERROR
/// events are appended to a JSON-lines log under the app's cache
/// directory so postmortem extraction is possible even when no remote
/// reporter has been wired in. The file is capped at 1 MB to bound disk
/// usage.
class AppLogger {
  AppLogger._();

  static AppReporter _reporter = (_, __, ___) {};

  /// JSON-lines file under the app's cache dir. `null` until
  /// [init] has run.
  static File? _logFile;
  static const int _maxBytes = 1024 * 1024; // 1 MiB

  /// Bind a production crash reporter (e.g. Crashlytics). Safe to call
  /// once at app startup before any logging happens.
  static void bindReporter(AppReporter reporter) {
    _reporter = reporter;
  }

  /// Initialize persistent logging. Call once from `main()` after
  /// `WidgetsFlutterBinding.ensureInitialized()` and after the platform
  /// channel for `path_provider` is ready.
  static Future<void> init() async {
    try {
      final dir = await getTemporaryDirectory();
      _logFile = File('${dir.path}/peblo_story_buddy.log');
      // Best-effort: ignore file errors — logging must never crash the app.
      if (await _logFile!.exists()) {
        final size = await _logFile!.length();
        if (size > _maxBytes) {
          // Truncate to keep the recent tail. Newer entries are more
          // useful than old ones for postmortem.
          final lines = await _logFile!.readAsLines();
          final tail = lines.sublist(lines.length ~/ 2);
          // BUG-G fix: join with newlines AND add a trailing newline so
          // the next append() starts on a fresh line rather than fusing
          // with the last tail entry, which would corrupt that log record.
          await _logFile!.writeAsString('${tail.join('\n')}\n');
        }
      }
    } catch (e) {
      // path_provider may not be available in tests or on Web.
      _logFile = null;
    }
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
    // BUG-013 / HC-10 fix: always also emit to dart:developer so a
    // connected IDE or `adb logcat` shows the event, regardless of
    // kDebugMode.
    developer.log(line, name: tag, level: _toLevelInt(level),
        error: error, stackTrace: st);

    // Persist ERROR events so they're recoverable from the device.
    if (level == 'ERROR' && _logFile != null) {
      // Fire-and-forget; never block the UI thread.
      unawaited(_appendToFile(line));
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

  static Future<void> _appendToFile(String line) async {
    try {
      final f = _logFile;
      if (f == null) return;
      await f.writeAsString('$line\n', mode: FileMode.append, flush: false);
    } catch (_) {
      // Disk full / sandboxed / etc. — silently drop. Never crash.
    }
  }

  static int _toLevelInt(String level) {
    switch (level) {
      case 'ERROR':
        return 1000;
      case 'WARN':
        return 900;
      case 'INFO':
        return 800;
      default:
        return 700;
    }
  }
}
