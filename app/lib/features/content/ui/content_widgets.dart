import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../data/content_api.dart';

String typeLabel(AppLocalizations l10n, ContentType t) => switch (t) {
  ContentType.exercise => l10n.contentTypeExercise,
  ContentType.article => l10n.contentTypeArticle,
  ContentType.story => l10n.contentTypeStory,
  ContentType.music => l10n.contentTypeMusic,
  ContentType.video => l10n.contentTypeVideo,
  ContentType.recitation => l10n.contentTypeRecitation,
};

(IconData, Color, Color) typeStyle(ContentType t) => switch (t) {
  ContentType.exercise => (
    Icons.self_improvement_rounded,
    AppColors.green,
    AppColors.bgGreen,
  ),
  ContentType.article => (
    Icons.article_outlined,
    AppColors.blue,
    AppColors.bgBlue,
  ),
  ContentType.story => (
    Icons.auto_stories_outlined,
    AppColors.purple,
    AppColors.bgPurple,
  ),
  ContentType.music => (
    Icons.music_note_rounded,
    AppColors.teal,
    AppColors.bgGreen,
  ),
  ContentType.video => (
    Icons.play_circle_outline_rounded,
    AppColors.redText,
    AppColors.redBg,
  ),
  ContentType.recitation => (
    Icons.menu_book_rounded,
    AppColors.tealDark,
    AppColors.bgCream,
  ),
};

/// The text of an item in the app's language (English when missing).
String itemText(BuildContext context, Map<String, String> texts) =>
    pickText(texts, Localizations.localeOf(context));

/// Opens an item: its own screen ("breathing-478") or its detail page.
void openItem(BuildContext context, ContentItem item) {
  context.push(AppPaths.content(item.id));
}

/// A library card: icon by type, title, short description, minutes, heart.
class ContentCard extends StatelessWidget {
  const ContentCard({super.key, required this.item, this.badge});

  final ContentItem item;

  /// e.g. "For your level" on a suggestion.
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, fg, bg) = typeStyle(item.type);
    final desc = itemText(context, item.description);
    return AppCard(
      key: ValueKey('content-${item.id}'),
      onTap: () => openItem(context, item),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemText(context, item.title),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                if (desc.isNotEmpty)
                  Text(
                    desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMid,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  [
                    typeLabel(l10n, item.type),
                    l10n.contentMinutes(item.durationMinutes),
                    ?badge,
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: 12,
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (item.isFavourite)
            const Padding(
              padding: EdgeInsetsDirectional.only(start: 6),
              child: PopIn(
                child: Icon(
                  Icons.favorite_rounded,
                  color: AppColors.red,
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "How stressed do you feel?" 1 (calm) … 10 (very), used before and after.
class StressRatingSlider extends StatelessWidget {
  const StressRatingSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.sliderKey,
  });

  final String label;
  final int? value;
  final ValueChanged<int> onChanged;
  final String sliderKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value == null ? label : '$label: $value / 10',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Slider(
          key: ValueKey(sliderKey),
          min: 1,
          max: 10,
          divisions: 9,
          value: (value ?? 5).toDouble(),
          activeColor: value == null ? AppColors.borderGreen : AppColors.teal,
          label: '${value ?? 5}',
          onChanged: (v) => onChanged(v.round()),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.ratingCalm,
                style: const TextStyle(fontSize: 11, color: AppColors.textMid),
              ),
            ),
            Text(
              l10n.ratingVery,
              style: const TextStyle(fontSize: 11, color: AppColors.textMid),
            ),
          ],
        ),
      ],
    );
  }
}
