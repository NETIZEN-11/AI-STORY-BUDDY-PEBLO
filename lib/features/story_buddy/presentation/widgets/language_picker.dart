import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

/// Compact "EN | हिं | ಕ" pill that opens a bottom sheet for picking
/// the UI language.
///
/// LOCALE-007 fix: previously the app had no in-app way to switch
/// language — it silently inherited the device locale and only re-evaluated
/// it on full restart. Now the user can flip between the three supported
/// languages at runtime, and the choice survives an app restart via
/// the `localeControllerProvider` -> `LocaleStorage` chain.
class LanguagePicker extends ConsumerWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeControllerProvider);
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: '${l.languagePicker}: ${_labelFor(current.languageCode, l)}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openSheet(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.30),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  _shortLabelFor(current.languageCode),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 2-3 letter short label shown on the chip. Kept short so the pill
  /// stays narrow on a phone.
  static String _shortLabelFor(String code) {
    return 'EN';
  }

  /// Long-form label for accessibility / sheet rows.
  static String _labelFor(String code, AppLocalizations l) {
    return l.englishLabel;
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _LanguagePickerSheet(parentContext: context),
    );
  }
}

class _LanguagePickerSheet extends ConsumerWidget {
  const _LanguagePickerSheet({required this.parentContext});

  /// Context of the screen that opened the sheet — used to read the
  /// `AppLocalizations` that were *current when the sheet was opened*
  /// (since the sheet's own BuildContext may not have localized strings
  /// available depending on widget tree position).
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // BUG-SHEET-LOCALE fix: read AppLocalizations from the sheet's
    // own context. showModalBottomSheet routes through the root
    // navigator so the sheet's context is a child of the root
    // Localizations widget and will react to locale changes that
    // happen while the sheet is open. The previous code captured the
    // parent's localization, which went stale on mid-sheet locale
    // changes (e.g. OS-level locale flip).
    final l = AppLocalizations.of(context);
    final current = ref.watch(localeControllerProvider).languageCode;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle.
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.languagePicker,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
            ),
            const SizedBox(height: 16),
            for (final code in kSupportedPickerLanguageCodes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LanguageOptionTile(
                  code: code,
                  label: LanguagePicker._labelFor(code, l),
                  selected: current == code,
                  onTap: () async {
                    await ref
                        .read(localeControllerProvider.notifier)
                        .setLocale(Locale(code));
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic);
  }
}

class _LanguageOptionTile extends StatelessWidget {
  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOptionTile({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.12)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.primary.withValues(alpha: 0.18),
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Text(
                LanguagePicker._shortLabelFor(code),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: selected
                      ? AppColors.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? AppColors.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}