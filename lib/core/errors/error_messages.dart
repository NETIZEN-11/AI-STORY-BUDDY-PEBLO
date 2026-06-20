import 'dart:async';
import 'dart:io';

import '../../core/constants/app_strings.dart';
import 'story_failure.dart';

/// Maps arbitrary exceptions thrown by the data layer to friendly,
/// kid-appropriate messages. Avoids leaking stack-trace noise into the
/// UI (BUG-031) but still distinguishes the cases a parent / support
/// agent would actually want to act on (DEPLOY-004).
String friendlyErrorMessage(Object error) {
  if (error is TtsFailure) return AppStrings.errorNoTts;
  if (error is TtsUnsupported) return AppStrings.errorNoTts;
  if (error is TimeoutException) return AppStrings.errorGeneric;
  if (error is FormatException) return AppStrings.errorGeneric;
  if (error is SocketException) return AppStrings.errorGeneric;
  if (error is HttpException) return AppStrings.errorGeneric;
  return AppStrings.errorGeneric;
}
