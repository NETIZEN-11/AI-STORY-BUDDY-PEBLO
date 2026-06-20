// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Peblo Story Buddy';

  @override
  String get storyTitle => 'Pip\'s Shiny Gear';

  @override
  String get storyBody =>
      'Once upon a time, a clever little robot named Pip lost his shiny blue gear in the Whispering Woods. Brave and curious, Pip set out to find it. The wind whispered through the leaves, guiding him deeper into the forest, where twinkling fireflies lit his path home.';

  @override
  String get readMe => 'Read Me a Story';

  @override
  String get reading => 'Reading...';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Try Again';

  @override
  String get buddyHello => 'Hi friend! Tap below and I\'ll read you a story.';

  @override
  String get buddyReading => 'Shhh... listen carefully!';

  @override
  String get buddySuccess => 'Yay! You did it!';

  @override
  String get quizTitle => 'Quick Quiz!';

  @override
  String get correct => 'Correct!';

  @override
  String get wrong => 'Oops! Try once more';

  @override
  String get errorGeneric => 'Oops! Story Buddy is resting. Let\'s try again.';

  @override
  String get errorNoTts => 'Your device can\'t read stories right now.';
}
