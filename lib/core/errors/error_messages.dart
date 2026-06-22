import 'dart:async';
import 'dart:io';

import 'story_failure.dart';

/// Categorizes an exception thrown by the data layer so the UI can
/// resolve it to a kid-appropriate localized string without leaking
/// stack-trace noise into widgets (BUG-031 fix).
///
/// Keeping this as a typed enum (rather than a string) means the data
/// layer never depends on `AppLocalizations`, and the UI can map each
/// category to the correct translated string at the widget tree.
///
/// BUG-006 fix: a `TimeoutException` now resolves to its own category
/// so the UI can show a "slow network" message distinct from a generic
/// "something went wrong" message.
enum ErrorCategory { noTts, timeout, generic }

/// Maps an arbitrary thrown object to a kid-safe [ErrorCategory].
///
/// Distinct cases (TTS unavailable, network failure, timeout) are
/// preserved so a parent / support agent can act on them — but the
/// stack trace is dropped (DEPLOY-004).
ErrorCategory categorizeError(Object error) {
  if (error is TtsFailure) return ErrorCategory.noTts;
  if (error is TtsUnsupported) return ErrorCategory.noTts;
  if (error is TimeoutException) return ErrorCategory.timeout;
  if (error is FormatException) return ErrorCategory.generic;
  if (error is SocketException) return ErrorCategory.generic;
  if (error is HttpException) return ErrorCategory.generic;
  return ErrorCategory.generic;
}
