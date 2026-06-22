import 'dart:convert';
import 'dart:ui' show Locale;

import '../../domain/entities/story.dart';
import '../models/quiz_model.dart';

/// In a real build this would hit our backend. For the challenge we
/// use a local fixture wrapped in the same async contract, so swapping
/// it for an HTTP call later requires no UI changes.
abstract class StoryRepository {
  /// Fetch the story translated into [locale].
  ///
  /// BUG-060 fix: the repository is locale-aware so a Hindi device
  /// gets the Hindi poem body — not an English poem under a Hindi title.
  Future<Story> fetchCurrentStory(Locale locale);
}

/// Local fixture repository.
///
/// The story text and quiz payload are encoded as JSON so the data
/// layer exercises the same parse / validate path that an HTTP-backed
/// implementation will use. Translations live alongside the English
/// fixture so the data layer can be swapped for an HTTP call that
/// returns a localized payload without UI changes.
class LocalStoryRepository implements StoryRepository {
  // Mirror of lib/l10n/app_en.arb poemBody, kept as JSON to flow through
  // the validation path on every fetch.
  static const String _poemTitleEn = 'Milo the Little Kitten';
  static const String _poemBodyEn =
      'Milo the kitten tiptoed out one day,\nTo chase the silver raindrops at play. '
      'The garden was wet, the puddles were deep,\nAnd Milo was lost, with a scared little peep.\n\n'
      'He mewed and he mewed for his warm yellow bed,\nAnd thought of the saucer of milk just ahead. '
      'Then out from the hedge came a firefly bright,\nWho hummed, "Follow me, little one — follow my light."\n\n'
      'They splashed through the rain, through the whispering trees,\n'
      'Past robins and hedgehogs and buzzing bumblebees. '
      'The firefly glowed like a tiny gold star,\nAnd Milo felt brave, no matter how far.\n\n'
      'At last through the gate, he saw home\'s golden glow,\nHe purred, "Thank you, friend," with a heart all aglow. '
      'He curled on his blanket, soft, snug, and warm,\nSafe, sleepy, and dreaming — safe from the storm.';

  static const String _poemTitleHi = 'मिलो नन्हीं बिल्ली';
  static const String _poemBodyHi =
      'मिलो बिल्ली चुपके से निकली एक दिन,\nचाँदी की बूँदों के पीछे भागी वो मन। '
      'बगिया भीगी, गड्ढे थे गहरे,\nमिलो डर गई, म्याऊँ की आवाज़ थी थोड़ी बहरे।\n\n'
      'उसने अपने पीले बिस्तर को याद किया,\nदूध की कटोरी का भी सपना बनाया। '
      'तभी झाड़ी से निकली एक जुगनू प्यारी,\nबोली "मेरी रोशनी के पीछे आ, मेरी प्यारी।"\n\n'
      'बारिश में भीगे, पेड़ों की फुसफुसाहट में,\nगौरैया, कंटीला सुअर, भँवरे की मधुर आहट में। '
      'जुगनू चमकता जैसे सोने का तारा,\nमिलो हिम्मत से चली, चाहे दूर हो नज़ारा।\n\n'
      'आख़िर में गेट से घर की सुनहरी रोशनी दिखी,\nम्याऊँ कर बोली "शुक्रिया दोस्त", ख़ुशी खिली। '
      'कम्बल पर लोटी, नरम और गरम,\nसुरक्षित, नींद में, तूफ़ान से दूर, मिलो सुकून से भरम।';

  static const String _poemTitleKn = 'ಮಿಲೋ ಚಿಕ್ಕ ಬೆಕ್ಕು';
  static const String _poemBodyKn =
      'ಮಿಲೋ ಬೆಕ್ಕು ಒಂದು ದಿನ ಮೆಲುಕಾಡಿ ಹೊರಟಿತು,\n'
      'ಬೆಳ್ಳಿ ಮಳೆ ಹನಿಗಳನ್ನು ಅಟ್ಟಿಕೊಂಡು ಹೋಯಿತು.\n'
      'ತೋಟ ಒದ್ದೆಯಾಗಿತ್ತು, ಗುಂಡಿಗಳು ಆಳವಾಗಿದ್ದವು,\n'
      'ಮಿಲೋ ಕಳೆದುಕೊಂಡಿತು, ಹೆದರಿ ಒಂದು ಸಣ್ಣ ಅಳು ಬಂತು.\n\n'
      'ತನ್ನ ಬೆಚ್ಚಗಿನ ಹಳದಿ ಹಾಸಿಗೆಯನ್ನು ನೆನಪಿಸಿಕೊಂಡಿತು,\n'
      'ಮುಂದೆ ಇದ್ದ ಹಾಲಿನ ಬಟ್ಟಲನ್ನೂ ಯೋಚಿಸಿತು.\n'
      'ಆಗ ಬೇಲಿಯಿಂದ ಹೊರಬಂದಿತು ಹೊಳೆಯುವ ಜುಗುಮನೆ,\n'
      '"ನನ್ನ ಬೆಳಕನ್ನು ಹಿಡಿ, ಪುಟ್ಟವಳೇ" ಎಂದಿತು ಸಿಹಿಯಾಗಿ.\n\n'
      'ಮಳೆಯಲ್ಲಿ ನೆನೆದು, ಮರಗಳ ಗುಸುಗುಸಿನಲ್ಲಿ,\n'
      'ಗುಬ್ಬಚ್ಚಿ, ಮುಳ್ಳುಹಂದಿ, ಜೇನುನೊಣಗಳ ಸದ್ದಿನಲ್ಲಿ.\n'
      'ಜುಗುಮನೆ ಹೊಳೆಯಿತು ಚಿನ್ನದ ನಕ್ಷತ್ರದಂತೆ,\n'
      'ಮಿಲೋಗೆ ಧೈರ್ಯ ಬಂತು, ಎಷ್ಟೇ ದೂರ ಹೋದರೂ ನೆಮ್ಮದಿಯಿತು.\n\n'
      'ಕೊನೆಗೆ ಗೇಟ್ ಮೂಲಕ ಮನೆಯ ಬಂಗಾರದ ಬೆಳಕು ಕಂಡಿತು,\n'
      '"ಧನ್ಯವಾದ ಸ್ನೇಹಿತ" ಎಂದು ಮೊಳಗಿತು ಮನಸಾರೆ.\n'
      'ಮೆತ್ತನೆಯ, ಬೆಚ್ಚಗಿನ ಕಂಬಳಿಯಲ್ಲಿ ಸುತ್ತಿಕೊಂಡಿತು,\n'
      'ಸುರಕ್ಷಿತ, ನಿದ್ರೆಯಲ್ಲಿ, ಬಿರುಗಾಳಿಯಿಂದ ದೂರ, ಸಮಾಧಾನದಿಂದ ಮಲಗಿತು.';

  static const String _quizPayload = '''
{
  "questions": [
    {
      "question": "What is the name of the little kitten in the poem?",
      "options": ["Milo", "Pip", "Luna", "Whiskers"],
      "answer": "Milo"
    },
    {
      "question": "What was Milo chasing at the start of the poem?",
      "options": ["A red ball", "Silver raindrops", "A yellow bird", "A wet leaf"],
      "answer": "Silver raindrops"
    },
    {
      "question": "Who came out of the hedge to help Milo find his way?",
      "options": ["A friendly firefly", "A buzzing bee", "A robin", "A hedgehog"],
      "answer": "A friendly firefly"
    },
    {
      "question": "Where did Milo fall asleep at the end?",
      "options": ["In a tree", "Under the hedge", "On his warm blanket at home", "By the puddles"],
      "answer": "On his warm blanket at home"
    }
  ]
}
''';

  @override
  Future<Story> fetchCurrentStory(Locale locale) async {
    // Simulated network latency to exercise the loading state.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final quizzes =
        QuizListDto.fromJson(jsonDecode(_quizPayload) as Map<String, dynamic>)
            .toDomain();

    final (title, body) = _resolvePoem(locale);
    return Story(title: title, body: body, quizzes: quizzes);
  }

  /// Resolve the (title, body) pair for the given locale.
  ///
  /// BUG-060 fix: a Hindi device gets the Hindi poem, a Kannada device
  /// gets the Kannada poem, and an unsupported locale gracefully falls
  /// back to English — no white screen, no missing strings.
  (String, String) _resolvePoem(Locale locale) {
    switch (locale.languageCode) {
      case 'hi':
        return (_poemTitleHi, _poemBodyHi);
      case 'kn':
        return (_poemTitleKn, _poemBodyKn);
      case 'en':
      default:
        return (_poemTitleEn, _poemBodyEn);
    }
  }
}
