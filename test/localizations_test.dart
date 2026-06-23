import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:peblo_story_buddy/l10n/app_localizations.dart';
import 'package:peblo_story_buddy/l10n/app_localizations_en.dart';

void main() {
  group('AppLocalizations', () {
    test('English loads by default', () {
      expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
      final loc = AppLocalizationsEn();
      expect(loc.appTitle, 'Peblo Story Buddy');
      expect(loc.poemTitle, 'Milo the Little Kitten');
      expect(loc.q1Answer, 'Milo');
    });

    test('supportedLocales includes only en', () {
      final codes = AppLocalizations.supportedLocales
          .map((l) => l.languageCode)
          .toList();
      expect(codes, ['en']);
    });
  });
}