// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kannada (`kn`).
class AppLocalizationsKn extends AppLocalizations {
  AppLocalizationsKn([String locale = 'kn']) : super(locale);

  @override
  String get appTitle => 'ಪೆಬ್ಲೋ ಸ್ಟೋರಿ ಬಡ್ಡಿ';

  @override
  String get poemTitle => 'ಮಿಲೋ ಚಿಕ್ಕ ಬೆಕ್ಕು';

  @override
  String get poemBody =>
      'ಮಿಲೋ ಬೆಕ್ಕು ಒಂದು ದಿನ ಮೆಲುಕಾಡಿ ಹೊರಟಿತು,\nಬೆಳ್ಳಿ ಮಳೆ ಹನಿಗಳನ್ನು ಅಟ್ಟಿಕೊಂಡು ಹೋಯಿತು.\nತೋಟ ಒದ್ದೆಯಾಗಿತ್ತು, ಗುಂಡಿಗಳು ಆಳವಾಗಿದ್ದವು,\nಮಿಲೋ ಕಳೆದುಕೊಂಡಿತು, ಹೆದರಿ ಒಂದು ಸಣ್ಣ ಅಳು ಬಂತು.\n\nತನ್ನ ಬೆಚ್ಚಗಿನ ಹಳದಿ ಹಾಸಿಗೆಯನ್ನು ನೆನಪಿಸಿಕೊಂಡಿತು,\nಮುಂದೆ ಇದ್ದ ಹಾಲಿನ ಬಟ್ಟಲನ್ನೂ ಯೋಚಿಸಿತು.\nಆಗ ಬೇಲಿಯಿಂದ ಹೊರಬಂದಿತು ಹೊಳೆಯುವ ಜುಗುಮನೆ,\n\"ನನ್ನ ಬೆಳಕನ್ನು ಹಿಡಿ, ಪುಟ್ಟವಳೇ\" ಎಂದಿತು ಸಿಹಿಯಾಗಿ.\n\nಮಳೆಯಲ್ಲಿ ನೆನೆದು, ಮರಗಳ ಗುಸುಗುಸಿನಲ್ಲಿ,\nಗುಬ್ಬಚ್ಚಿ, ಮುಳ್ಳುಹಂದಿ, ಜೇನುನೊಣಗಳ ಸದ್ದಿನಲ್ಲಿ.\nಜುಗುಮನೆ ಹೊಳೆಯಿತು ಚಿನ್ನದ ನಕ್ಷತ್ರದಂತೆ,\nಮಿಲೋಗೆ ಧೈರ್ಯ ಬಂತು, ಎಷ್ಟೇ ದೂರ ಹೋದರೂ ನೆಮ್ಮದಿಯಿತು.\n\nಕೊನೆಗೆ ಗೇಟ್ ಮೂಲಕ ಮನೆಯ ಬಂಗಾರದ ಬೆಳಕು ಕಂಡಿತು,\n\"ಧನ್ಯವಾದ ಸ್ನೇಹಿತ\" ಎಂದು ಮೊಳಗಿತು ಮನಸಾರೆ.\nಮೆತ್ತನೆಯ, ಬೆಚ್ಚಗಿನ ಕಂಬಳಿಯಲ್ಲಿ ಸುತ್ತಿಕೊಂಡಿತು,\nಸುರಕ್ಷಿತ, ನಿದ್ರೆಯಲ್ಲಿ, ಬಿರುಗಾಳಿಯಿಂದ ದೂರ, ಸಮಾಧಾನದಿಂದ ಮಲಗಿತು.';

  @override
  String get readMe => 'ನನಗೆ ಕಥೆ ಹೇಳಿ';

  @override
  String get reading => 'ಓದುತ್ತಿದ್ದೇನೆ...';

  @override
  String get loading => 'ಲೋಡ್ ಆಗುತ್ತಿದೆ...';

  @override
  String get retry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get showQuiz => 'ರಸಪ್ರಶ್ನೆ ತೋರಿಸಿ';

  @override
  String get buddyHello =>
      'ನಮಸ್ಕಾರ ಸ್ನೇಹಿತ! ಕೆಳಗೆ ಒತ್ತಿ, ನಾನು ನಿಮಗೆ ಕಥೆ ಹೇಳುತ್ತೇನೆ.';

  @override
  String get buddyReading => 'ಶ್ಶ್... ಚೆನ್ನಾಗಿ ಕೇಳಿ!';

  @override
  String get buddySuccess => 'ಯಾಹೂ! ನೀವು ಮಾಡಿದಿರಿ!';

  @override
  String get quizTitle => 'ಒಂದು ಸಣ್ಣ ರಸಪ್ರಶ್ನೆ!';

  @override
  String quizProgress(int current, int total) {
    return 'ಪ್ರಶ್ನೆ $current ರಲ್ಲಿ $total';
  }

  @override
  String get correct => 'ಸರಿಯಾಗಿದೆ!';

  @override
  String get wrong => 'ಅಯ್ಯೋ! ಒಮ್ಮೆ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get allDone => 'ವಾಹ್! ಎಲ್ಲಾ ಪ್ರಶ್ನೆಗಳನ್ನೂ ಮುಗಿಸಿದ್ದೀರಿ!';

  @override
  String get nextQuestion => 'ಮುಂದಿನ ಪ್ರಶ್ನೆ!';

  @override
  String get errorGeneric =>
      'ಅಯ್ಯೋ! ಸ್ಟೋರಿ ಬಡ್ಡಿ ಸ್ವಲ್ಪ ವಿಶ್ರಾಂತಿ ತೆಗೆದುಕೊಳ್ಳುತ್ತಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸೋಣ.';

  @override
  String get errorNoTts => 'ನಿಮ್ಮ ಫೋನ್ ಈಗ ಕಥೆಗಳನ್ನು ಓದಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String get errorSlowNetwork =>
      'ಕಥೆ ಲೋಡ್ ಆಗಲು ಸ್ವಲ್ಪ ಸಮಯ ತೆಗೆದುಕೊಳ್ಳುತ್ತಿದೆ. ದಯವಿಟ್ಟು ನಿಮ್ಮ ಇಂಟರ್ನೆಟ್ ಪರಿಶೀಲಿಸಿ ಮತ್ತು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get noQuizzes =>
      'ಈ ಕಥೆಗೆ ಇನ್ನೂ ಪ್ರಶ್ನೆಗಳಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಬನ್ನಿ!';

  @override
  String get languagePicker => 'ಭಾಷೆ';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get kannadaLabel => 'ಕನ್ನಡ';

  @override
  String get q1Question => 'ಕವಿತೆಯಲ್ಲಿ ಚಿಕ್ಕ ಬೆಕ್ಕಿನ ಹೆಸರೇನು?';

  @override
  String get q1Option0 => 'ಮಿಲೋ';

  @override
  String get q1Option1 => 'ಪಿಪ್';

  @override
  String get q1Option2 => 'ಚಂದ್ರ';

  @override
  String get q1Option3 => 'ಮೀಸೆ';

  @override
  String get q1Answer => 'ಮಿಲೋ';

  @override
  String get q2Question => 'ಮಿಲೋ ಮೊದಲಿಗೆ ಯಾವುದನ್ನು ಅಟ್ಟಿಕೊಂಡು ಹೋಗುತ್ತಿತ್ತು?';

  @override
  String get q2Option0 => 'ಕೆಂಪು ಚೆಂಡು';

  @override
  String get q2Option1 => 'ಬೆಳ್ಳಿ ಮಳೆ ಹನಿಗಳು';

  @override
  String get q2Option2 => 'ಹಳದಿ ಹಕ್ಕಿ';

  @override
  String get q2Option3 => 'ಒದ್ದೆ ಎಲೆ';

  @override
  String get q2Answer => 'ಬೆಳ್ಳಿ ಮಳೆ ಹನಿಗಳು';

  @override
  String get q3Question => 'ಮಿಲೋಗೆ ದಾರಿ ತೋರಲು ಬೇಲಿಯಿಂದ ಯಾರು ಬಂದರು?';

  @override
  String get q3Option0 => 'ಒಂದು ಸ್ನೇಹಮಯ ಜುಗುಮನೆ';

  @override
  String get q3Option1 => 'ಒಂದು ಜೇನುನೊಣ';

  @override
  String get q3Option2 => 'ಒಂದು ಗುಬ್ಬಚ್ಚಿ';

  @override
  String get q3Option3 => 'ಒಂದು ಮುಳ್ಳುಹಂದಿ';

  @override
  String get q3Answer => 'ಒಂದು ಸ್ನೇಹಮಯ ಜುಗುಮನೆ';

  @override
  String get q4Question => 'ಕೊನೆಗೆ ಮಿಲೋ ಎಲ್ಲಿ ಮಲಗಿತು?';

  @override
  String get q4Option0 => 'ಮರದ ಮೇಲೆ';

  @override
  String get q4Option1 => 'ಬೇಲಿಯ ಕೆಳಗೆ';

  @override
  String get q4Option2 => 'ಮನೆಯಲ್ಲಿ ತನ್ನ ಬೆಚ್ಚಗಿನ ಕಂಬಳಿಯ ಮೇಲೆ';

  @override
  String get q4Option3 => 'ಗುಂಡಿಗಳ ಬಳಿ';

  @override
  String get q4Answer => 'ಮನೆಯಲ್ಲಿ ತನ್ನ ಬೆಚ್ಚಗಿನ ಕಂಬಳಿಯ ಮೇಲೆ';
}
