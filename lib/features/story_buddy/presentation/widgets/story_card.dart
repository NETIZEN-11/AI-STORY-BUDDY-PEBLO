import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_colors.dart';

/// Displays the story title + body inside a friendly, rounded card.
///
/// Bigger, rounder, softer — tuned for the 5–10 audience.
class StoryCard extends StatelessWidget {
  final String title;
  final String body;

  const StoryCard({
    super.key,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.primary;
    final bodyColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;

    return Semantics(
      container: true,
      header: true,
      label: 'Story: $title',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.darkStoryCardGradient
              : AppColors.storyCardGradient,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.18),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.10),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.menu_book_rounded,
                    color: AppColors.primary, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: titleColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Use a slightly larger body font for early readers.
            DefaultTextStyle.merge(
              style: (theme.textTheme.bodyLarge ??
                      const TextStyle(fontSize: 16))
                  .copyWith(
                color: bodyColor,
                height: 1.55,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              child: Text(body),
            ),
          ],
        ),
      ),
    )
        .animate(key: ValueKey(title))
        .fadeIn(duration: 350.ms)
        .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }
}
