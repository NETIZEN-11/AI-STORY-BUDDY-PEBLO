import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/story_repository.dart';
import '../../domain/entities/story.dart';

/// Repository provider — easy to swap for a network-backed implementation.
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  return LocalStoryRepository();
});

/// Async-loaded current story (story + quiz payload).
///
/// BUG-022 fix: keep the loaded story alive across screen rebuilds so a
/// hot-reload or a screen pop/push doesn't re-trigger a network round-trip.
final storyProvider = FutureProvider<Story>((ref) async {
  ref.keepAlive();
  final repo = ref.watch(storyRepositoryProvider);
  return repo.fetchCurrentStory();
});