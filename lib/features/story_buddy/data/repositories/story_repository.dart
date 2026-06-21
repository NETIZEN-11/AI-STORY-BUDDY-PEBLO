import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/story.dart';
import '../models/quiz_model.dart';

/// In a real build this would hit our backend. For the challenge we
/// use a local fixture wrapped in the same async contract, so swapping
/// it for an HTTP call later requires no UI changes.
abstract class StoryRepository {
  Future<Story> fetchCurrentStory();
}

class LocalStoryRepository implements StoryRepository {
  static const Map<String, dynamic> _quizJson = {
    'question': 'What colour was Pip the Robot\'s lost gear?',
    'options': ['Red', 'Green', 'Blue', 'Yellow'],
    'answer': 'Blue',
  };

  @override
  Future<Story> fetchCurrentStory() async {
    // Simulated network latency to exercise the loading state.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return Story(
      title: AppStrings.storyTitle,
      body: AppStrings.storyBody,
      quiz: QuizDto.fromJson(_quizJson).toDomain(),
    );
  }
}
