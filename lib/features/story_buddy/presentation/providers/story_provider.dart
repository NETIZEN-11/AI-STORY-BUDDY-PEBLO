import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/story_repository.dart';
import '../../domain/entities/story.dart';

/// Repository provider — easy to swap for a network-backed implementation.
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  return LocalStoryRepository();
});

/// Provider that exposes the device's active [Locale].
///
/// BUG-060 fix: the story provider watches this so a locale change at
/// runtime (e.g. user switches the system language) re-resolves the
/// poem body without a full app restart.
final activeLocaleProvider = Provider<Locale>((ref) {
  // WidgetsBinding is the canonical source for the current locale.
  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  return dispatcher.locale;
});

/// Async-loaded current story (story + quiz payload) in the active locale.
///
/// BUG-022 fix: keep the loaded story alive across screen rebuilds so a
/// hot-reload or a screen pop/push doesn't re-trigger a fetch.
///
/// BUG-060 fix: re-fetch when the active locale changes.
final storyProvider = FutureProvider<Story>((ref) async {
  ref.keepAlive();
  final repo = ref.watch(storyRepositoryProvider);
  final locale = ref.watch(activeLocaleProvider);
  return repo.fetchCurrentStory(locale);
});
