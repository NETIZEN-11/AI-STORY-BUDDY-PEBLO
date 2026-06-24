import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/story_repository.dart';
import '../../domain/entities/story.dart';
import 'locale_provider.dart';

/// Repository provider — easy to swap for a network-backed implementation.
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  return LocalStoryRepository();
});

/// Timeout applied to the initial story load. Without this, a stuck
/// future (slow backend, Doze-paused isolate) leaves the screen on
/// `CircularProgressIndicator` forever with no retry surface.
/// BUG-STORY-TIMEOUT fix.
const _storyLoadTimeout = Duration(seconds: 10);

/// Async-loaded current story (story + quiz payload) in the active locale.
///
/// BUG-022 fix: keep the loaded story alive across screen rebuilds so a
/// hot-reload or a screen pop/push doesn't re-trigger a fetch.
///
/// LOCALE-003 fix: watches [localeControllerProvider] (stateful) so a
/// runtime picker change re-resolves the poem + quiz in the new
/// language — without this watch, the previous non-reactive
/// `activeLocaleProvider` only ever saw the launch-time device locale.
final storyProvider = FutureProvider<Story>((ref) async {
  ref.keepAlive();
  final repo = ref.watch(storyRepositoryProvider);
  final locale = ref.watch(localeControllerProvider);
  // BUG-STORY-TIMEOUT fix: cap the load so a hung future doesn't
  // leave the UI spinning forever. TimeoutException bubbles up to
  // the screen's `error:` branch which surfaces a retry button.
  return repo.fetchCurrentStory(locale).timeout(
        _storyLoadTimeout,
        onTimeout: () => throw TimeoutException('story fetch exceeded $_storyLoadTimeout'),
      );
});
