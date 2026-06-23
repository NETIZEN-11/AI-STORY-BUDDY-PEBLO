import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:peblo_story_buddy/l10n/app_localizations.dart';
import 'package:peblo_story_buddy/l10n/app_localizations_en.dart';
import 'package:peblo_story_buddy/l10n/app_localizations_hi.dart';
import 'package:peblo_story_buddy/l10n/app_localizations_kn.dart';

void main() {
  group('AppLocalizations', () {
    test('English loads by default', () {
      expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
      final loc = AppLocalizationsEn();
      expect(loc.appTitle, 'Peblo Story Buddy');
      expect(loc.poemTitle, 'Milo the Little Kitten');
      expect(loc.q1Answer, 'Milo');
    });

    test('Hindi is supported and key strings are translated', () {
      expect(AppLocalizations.delegate.isSupported(const Locale('hi')), isTrue);
      final loc = AppLocalizationsHi();
      expect(loc.appTitle, 'पेब्लो स्टोरी बडी');
      expect(loc.poemTitle, 'मिलो नन्हीं बिल्ली');
      expect(loc.q1Answer, 'मिलो');
      // Spot-check that the body mentions "मिलो" so we know the poem
      // translation is actually wired through.
      expect(loc.poemBody, contains('मिलो'));
      expect(loc.poemBody, contains('जुगनू'));
    });

    test('Kannada is supported and key strings are translated', () {
      expect(AppLocalizations.delegate.isSupported(const Locale('kn')), isTrue);
      final loc = AppLocalizationsKn();
      expect(loc.appTitle, 'ಪೆಬ್ಲೋ ಸ್ಟೋರಿ ಬಡ್ಡಿ');
      expect(loc.poemTitle, 'ಮಿಲೋ ಚಿಕ್ಕ ಬೆಕ್ಕು');
      expect(loc.q1Answer, 'ಮಿಲೋ');
      expect(loc.poemBody, contains('ಮಿಲೋ'));
      expect(loc.poemBody, contains('ಜುಗುಮನೆ'));
    });

    test('quizProgress intl formats correctly in each locale', () {
      final en = AppLocalizationsEn();
      final hi = AppLocalizationsHi();
      final kn = AppLocalizationsKn();
      expect(en.quizProgress(1, 4), 'Question 1 of 4');
      expect(hi.quizProgress(2, 4), 'सवाल 2 में से 4');
      expect(kn.quizProgress(3, 4), 'ಪ್ರಶ್ನೆ 3 ರಲ್ಲಿ 4');
    });

    test('supportedLocales includes en, hi, kn', () {
      final codes = AppLocalizations.supportedLocales
          .map((l) => l.languageCode)
          .toList();
      expect(codes, containsAll(['en', 'hi', 'kn']));
    });
  });
}