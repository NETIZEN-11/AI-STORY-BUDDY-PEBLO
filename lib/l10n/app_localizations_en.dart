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
  String get poemTitle => 'Milo the Little Kitten';

  @override
  String get poemBody =>
      'Milo the kitten tiptoed out one day,\nTo chase the silver raindrops at play.\nThe garden was wet, the puddles were deep,\nAnd Milo was lost, with a scared little peep.\n\nHe mewed and he mewed for his warm yellow bed,\nAnd thought of the saucer of milk just ahead.\nThen out from the hedge came a firefly bright,\nWho hummed, \"Follow me, little one — follow my light.\"\n\nThey splashed through the rain, through the whispering trees,\nPast robins and hedgehogs and buzzing bumblebees.\nThe firefly glowed like a tiny gold star,\nAnd Milo felt brave, no matter how far.\n\nAt last through the gate, he saw home\'s golden glow,\nHe purred, \"Thank you, friend,\" with a heart all aglow.\nHe curled on his blanket, soft, snug, and warm,\nSafe, sleepy, and dreaming — safe from the storm.';

  @override
  String get readMe => 'Read Me a Story';

  @override
  String get reading => 'Reading...';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Try Again';

  @override
  String get showQuiz => 'Show Quiz';

  @override
  String get buddyHello => 'Hi friend! Tap below and I\'ll read you a story.';

  @override
  String get buddyReading => 'Shhh... listen carefully!';

  @override
  String get buddySuccess => 'Yay! You did it!';

  @override
  String get quizTitle => 'Quick Quiz!';

  @override
  String quizProgress(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String get correct => 'Correct!';

  @override
  String get wrong => 'Oops! Try once more';

  @override
  String get allDone => 'Wow! You finished all the questions!';

  @override
  String get nextQuestion => 'Next question!';

  @override
  String get errorGeneric => 'Oops! Story Buddy is resting. Let\'s try again.';

  @override
  String get errorNoTts => 'Your device can\'t read stories right now.';

  @override
  String get errorSlowNetwork =>
      'The story is taking a while to load. Please check your internet and try again.';

  @override
  String get noQuizzes =>
      'No quiz questions for this story yet. Check back soon!';

  @override
  String get languagePicker => 'Language';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get kannadaLabel => 'ಕನ್ನಡ';

  @override
  String get q1Question => 'What is the name of the little kitten in the poem?';

  @override
  String get q1Option0 => 'Milo';

  @override
  String get q1Option1 => 'Pip';

  @override
  String get q1Option2 => 'Luna';

  @override
  String get q1Option3 => 'Whiskers';

  @override
  String get q1Answer => 'Milo';

  @override
  String get q2Question => 'What was Milo chasing at the start of the poem?';

  @override
  String get q2Option0 => 'A red ball';

  @override
  String get q2Option1 => 'Silver raindrops';

  @override
  String get q2Option2 => 'A yellow bird';

  @override
  String get q2Option3 => 'A wet leaf';

  @override
  String get q2Answer => 'Silver raindrops';

  @override
  String get q3Question =>
      'Who came out of the hedge to help Milo find his way?';

  @override
  String get q3Option0 => 'A friendly firefly';

  @override
  String get q3Option1 => 'A buzzing bee';

  @override
  String get q3Option2 => 'A robin';

  @override
  String get q3Option3 => 'A hedgehog';

  @override
  String get q3Answer => 'A friendly firefly';

  @override
  String get q4Question => 'Where did Milo fall asleep at the end?';

  @override
  String get q4Option0 => 'In a tree';

  @override
  String get q4Option1 => 'Under the hedge';

  @override
  String get q4Option2 => 'On his warm blanket at home';

  @override
  String get q4Option3 => 'By the puddles';

  @override
  String get q4Answer => 'On his warm blanket at home';
}
