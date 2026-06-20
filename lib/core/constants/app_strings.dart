/// Static, localized text strings used throughout the app.
///
/// Centralized so they're easy to localize later.
class AppStrings {
  AppStrings._();

  // App
  static const String appTitle = 'Peblo Story Buddy';

  // Story
  static const String storyTitle = 'Pip\'s Shiny Gear';
  static const String storyBody =
      'Once upon a time, a clever little robot named Pip lost his shiny blue gear in the Whispering Woods. '
      'Brave and curious, Pip set out to find it. The wind whispered through the leaves, '
      'guiding him deeper into the forest, where twinkling fireflies lit his path home.';

  // Button states
  static const String readMe = 'Read Me a Story';
  static const String reading = 'Reading...';
  static const String retry = 'Try Again';

  // Buddy states
  static const String buddyHello = 'Hi friend! Tap below and I\'ll read you a story.';
  static const String buddyReading = 'Shhh... listen carefully!';
  static const String buddySuccess = 'Yay! You did it!';

  // Quiz
  static const String quizTitle = 'Quick Quiz!';
  static const String correct = 'Correct!';
  static const String wrong = 'Oops! Try once more';

  // Errors
  static const String errorGeneric =
      'Oops! Story Buddy is resting. Let\'s try again.';
  static const String errorNoTts =
      'Your device can\'t read stories right now.';
}
