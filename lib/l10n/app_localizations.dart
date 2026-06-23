import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('kn')
  ];

  /// The app name shown above the story card.
  ///
  /// In en, this message translates to:
  /// **'Peblo Story Buddy'**
  String get appTitle;

  /// Title of the bedtime poem that the buddy reads aloud.
  ///
  /// In en, this message translates to:
  /// **'Milo the Little Kitten'**
  String get poemTitle;

  /// The full poem body read aloud by the TTS engine.
  ///
  /// In en, this message translates to:
  /// **'Milo the kitten tiptoed out one day,\nTo chase the silver raindrops at play.\nThe garden was wet, the puddles were deep,\nAnd Milo was lost, with a scared little peep.\n\nHe mewed and he mewed for his warm yellow bed,\nAnd thought of the saucer of milk just ahead.\nThen out from the hedge came a firefly bright,\nWho hummed, \"Follow me, little one — follow my light.\"\n\nThey splashed through the rain, through the whispering trees,\nPast robins and hedgehogs and buzzing bumblebees.\nThe firefly glowed like a tiny gold star,\nAnd Milo felt brave, no matter how far.\n\nAt last through the gate, he saw home\'s golden glow,\nHe purred, \"Thank you, friend,\" with a heart all aglow.\nHe curled on his blanket, soft, snug, and warm,\nSafe, sleepy, and dreaming — safe from the storm.'**
  String get poemBody;

  /// No description provided for @readMe.
  ///
  /// In en, this message translates to:
  /// **'Read Me a Story'**
  String get readMe;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading...'**
  String get reading;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get retry;

  /// No description provided for @showQuiz.
  ///
  /// In en, this message translates to:
  /// **'Show Quiz'**
  String get showQuiz;

  /// No description provided for @buddyHello.
  ///
  /// In en, this message translates to:
  /// **'Hi friend! Tap below and I\'ll read you a story.'**
  String get buddyHello;

  /// No description provided for @buddyReading.
  ///
  /// In en, this message translates to:
  /// **'Shhh... listen carefully!'**
  String get buddyReading;

  /// No description provided for @buddySuccess.
  ///
  /// In en, this message translates to:
  /// **'Yay! You did it!'**
  String get buddySuccess;

  /// No description provided for @quizTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Quiz!'**
  String get quizTitle;

  /// Progress label shown above each question in the quiz card.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String quizProgress(int current, int total);

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get correct;

  /// No description provided for @wrong.
  ///
  /// In en, this message translates to:
  /// **'Oops! Try once more'**
  String get wrong;

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'Wow! You finished all the questions!'**
  String get allDone;

  /// No description provided for @nextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next question!'**
  String get nextQuestion;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Oops! Story Buddy is resting. Let\'s try again.'**
  String get errorGeneric;

  /// No description provided for @errorNoTts.
  ///
  /// In en, this message translates to:
  /// **'Your device can\'t read stories right now.'**
  String get errorNoTts;

  /// No description provided for @errorSlowNetwork.
  ///
  /// In en, this message translates to:
  /// **'The story is taking a while to load. Please check your internet and try again.'**
  String get errorSlowNetwork;

  /// Shown when a story payload returns zero quiz questions.
  ///
  /// In en, this message translates to:
  /// **'No quiz questions for this story yet. Check back soon!'**
  String get noQuizzes;

  /// Title shown at the top of the language picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languagePicker;

  /// No description provided for @englishLabel.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLabel;

  /// No description provided for @hindiLabel.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindiLabel;

  /// No description provided for @kannadaLabel.
  ///
  /// In en, this message translates to:
  /// **'ಕನ್ನಡ'**
  String get kannadaLabel;

  /// Quiz question 1 (character identity).
  ///
  /// In en, this message translates to:
  /// **'What is the name of the little kitten in the poem?'**
  String get q1Question;

  /// No description provided for @q1Option0.
  ///
  /// In en, this message translates to:
  /// **'Milo'**
  String get q1Option0;

  /// No description provided for @q1Option1.
  ///
  /// In en, this message translates to:
  /// **'Pip'**
  String get q1Option1;

  /// No description provided for @q1Option2.
  ///
  /// In en, this message translates to:
  /// **'Luna'**
  String get q1Option2;

  /// No description provided for @q1Option3.
  ///
  /// In en, this message translates to:
  /// **'Whiskers'**
  String get q1Option3;

  /// No description provided for @q1Answer.
  ///
  /// In en, this message translates to:
  /// **'Milo'**
  String get q1Answer;

  /// Quiz question 2 (poem detail).
  ///
  /// In en, this message translates to:
  /// **'What was Milo chasing at the start of the poem?'**
  String get q2Question;

  /// No description provided for @q2Option0.
  ///
  /// In en, this message translates to:
  /// **'A red ball'**
  String get q2Option0;

  /// No description provided for @q2Option1.
  ///
  /// In en, this message translates to:
  /// **'Silver raindrops'**
  String get q2Option1;

  /// No description provided for @q2Option2.
  ///
  /// In en, this message translates to:
  /// **'A yellow bird'**
  String get q2Option2;

  /// No description provided for @q2Option3.
  ///
  /// In en, this message translates to:
  /// **'A wet leaf'**
  String get q2Option3;

  /// No description provided for @q2Answer.
  ///
  /// In en, this message translates to:
  /// **'Silver raindrops'**
  String get q2Answer;

  /// Quiz question 3 (poem detail).
  ///
  /// In en, this message translates to:
  /// **'Who came out of the hedge to help Milo find his way?'**
  String get q3Question;

  /// No description provided for @q3Option0.
  ///
  /// In en, this message translates to:
  /// **'A friendly firefly'**
  String get q3Option0;

  /// No description provided for @q3Option1.
  ///
  /// In en, this message translates to:
  /// **'A buzzing bee'**
  String get q3Option1;

  /// No description provided for @q3Option2.
  ///
  /// In en, this message translates to:
  /// **'A robin'**
  String get q3Option2;

  /// No description provided for @q3Option3.
  ///
  /// In en, this message translates to:
  /// **'A hedgehog'**
  String get q3Option3;

  /// No description provided for @q3Answer.
  ///
  /// In en, this message translates to:
  /// **'A friendly firefly'**
  String get q3Answer;

  /// Quiz question 4 (poem detail).
  ///
  /// In en, this message translates to:
  /// **'Where did Milo fall asleep at the end?'**
  String get q4Question;

  /// No description provided for @q4Option0.
  ///
  /// In en, this message translates to:
  /// **'In a tree'**
  String get q4Option0;

  /// No description provided for @q4Option1.
  ///
  /// In en, this message translates to:
  /// **'Under the hedge'**
  String get q4Option1;

  /// No description provided for @q4Option2.
  ///
  /// In en, this message translates to:
  /// **'On his warm blanket at home'**
  String get q4Option2;

  /// No description provided for @q4Option3.
  ///
  /// In en, this message translates to:
  /// **'By the puddles'**
  String get q4Option3;

  /// No description provided for @q4Answer.
  ///
  /// In en, this message translates to:
  /// **'On his warm blanket at home'**
  String get q4Answer;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'kn'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
