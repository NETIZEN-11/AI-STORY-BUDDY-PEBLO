# Language Switching Fix Plan

## Context

The user reports that the 3-language setup (English, Hindi, Kannada) does not visibly change the UI. After auditing the localization stack, the issue is **not** the ARB files (they are well-formed and contain real translations), but the **runtime wiring**:

### Root causes found

1. **No in-app language switcher.** The app has zero UI for choosing a language. It silently uses `WidgetsBinding.instance.platformDispatcher.locale`, which is set by the OS at process start. If the user's phone is in English, every launch shows English — there is no way to switch from inside the app.

2. **Poem + quiz stay in English on locale mismatch.** `LocalStoryRepository._resolvePoem` does handle `hi`/`kn` correctly, **but**:
   - The poem is fetched **once** at startup via `storyProvider` (a `FutureProvider` with `keepAlive()`). Changing the OS language afterwards does **not** retrigger the fetch (the provider already resolved and is kept alive).
   - The quiz payload (`_quizPayload` JSON) is **hardcoded English only** — never translated. So even with a Hindi device locale, quiz questions and options still appear in English.

3. **`activeLocaleProvider` reads `platformDispatcher.locale` once.** Even though it claims to "watch the active locale" (`lib/features/story_buddy/presentation/providers/story_provider.dart:17-21`), it is a `Provider`, not a `StateNotifierProvider` — it never rebuilds when the OS locale changes. So changes to system language after first launch are ignored until a process restart.

4. **`pubspec.yaml` `flutter: generate: true` is set, but the user said "implementation" — implying they expect a working switcher**, not just a working system-locale fallback.

## Recommended Approach

Add a real in-app language switcher that:
- Lets the user pick from English / हिन्दी / ಕನ್ನಡ at runtime
- Persists the choice in `SharedPreferences` (lightweight, no extra heavy dependency)
- Drives the entire `MaterialApp` locale, the `storyProvider` fetch, and the TTS engine language

### Files to add
- `lib/core/storage/locale_storage.dart` — tiny `SharedPreferences` wrapper with `getLocale()` / `setLocale(Locale)`.

### Files to modify
1. `pubspec.yaml` — add `shared_preferences: ^2.2.3` dependency.
2. `lib/features/story_buddy/presentation/providers/locale_provider.dart` — **new** Riverpod `StateNotifierProvider<Locale>` that:
   - Reads initial value from `LocaleStorage` (falls back to device locale, then `en`).
   - Exposes `setLocale(Locale)` that writes through to storage and notifies listeners.
3. `lib/main.dart`:
   - Load saved locale asynchronously before `runApp` (so first frame is already localized).
   - Wrap `PebloStoryBuddyApp` in a `Consumer` and bind `MaterialApp.locale` to the new provider.
4. `lib/features/story_buddy/presentation/providers/story_provider.dart`:
   - Change `activeLocaleProvider` to a `StateNotifierProvider` (or just have the new locale provider be the source of truth and delete the old one).
   - The `storyProvider` `ref.watch(activeLocaleProvider)` already retriggers the future on change — that part works once the provider is stateful.
5. `lib/features/story_buddy/data/repositories/story_repository.dart`:
   - Localize the quiz payload. Add `_quizPayloadHi` and `_quizPayloadKn` JSON fixtures with translated questions/options/answers. Switch on locale just like the poem.
6. `lib/features/story_buddy/presentation/providers/tts_providers.dart`:
   - When locale changes, call `setLocale` on the `TtsService` again (currently it only fires once at startup). Use `ref.listen(localeProvider, ...)` to react.
7. `lib/features/story_buddy/presentation/screens/story_screen.dart` (or a new `language_picker.dart` widget):
   - Add a small language picker chip in the top app area (`Row` near the title) with three flags/labels (EN / हिं / ಕ) that opens a bottom sheet to pick.
   - Add the corresponding strings to the ARB files (e.g. `languagePicker`, `englishLabel`, `hindiLabel`, `kannadaLabel`).

### ARB additions
Add to all three ARB files (with appropriate translations):
- `languagePicker`: "Language"
- `englishLabel`: "English"
- `hindiLabel`: "हिन्दी"
- `kannadaLabel`: "ಕನ್ನಡ"

### Existing patterns reused
- Riverpod `StateNotifier` for state (see `quiz_provider.dart` and `story_provider.dart` for the existing pattern).
- `LocalStoryRepository._resolvePoem` switch-on-languageCode — the quiz payload will follow the same pattern.
- `AppTheme.light` / `AppTheme.dark` are unaffected.

## Verification

1. `flutter pub get` succeeds.
2. `flutter pub get` regenerates `lib/l10n/app_localizations*.dart` (the `generate: true` flag handles this on build).
3. `flutter analyze` clean.
4. `flutter test` — run the existing test suite to confirm nothing broke; add one new widget test that taps the language chip, picks Hindi, and asserts that `l.appTitle` is "पेब्लो स्टोरी बडी" and the poem body matches the Hindi fixture.
5. Manually launch the app on each platform (Android/iOS/Web) and confirm the picker switches all three (title, button, poem, quiz) without a restart.
6. Kill + relaunch — the previously selected language must be restored.
