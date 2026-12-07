import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/links.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/embed/video_embed.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// What a student will see: the picture, title and description; a video or
/// Quran recitation plays inside the portal (YouTube player); an article or
/// exercise shows its text; "Open link" opens the source in a new tab.
class ContentPreviewDialog extends ConsumerWidget {
  const ContentPreviewDialog({super.key, required this.item});

  final AdminContent item;

  static const _languages = {
    'en': 'English',
    'ur': 'اردو',
    'ur_latn': 'Roman Urdu',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final videoId = youTubeId(item.url);
    final body = {
      for (final e in item.body.entries)
        if (e.value.trim().isNotEmpty) e.key: e.value,
    };
    return Dialog(
      key: const ValueKey('content-preview'),
      backgroundColor: t.surface,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminTokens.radius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Preview',
                      style: TextStyle(color: t.textMuted, fontSize: 13),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('preview-close'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: t.textMuted),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AdminTokens.radiusSmall,
                      ),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: videoId != null
                            ? YouTubeEmbed(videoId: videoId)
                            : ContentThumb(item, fill: true),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Pill(typeLabel(item.type), tone: Tone.info),
                        Pill('${item.durationMinutes} min', tone: Tone.neutral),
                        if (!item.isActive)
                          const Pill('Hidden', tone: Tone.neutral),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.titleEn,
                      style: TextStyle(
                        color: t.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    for (final l in const ['ur', 'ur_latn'])
                      if ((item.title[l] ?? '').isNotEmpty)
                        Text(
                          item.title[l]!,
                          style: TextStyle(color: t.textMuted, fontSize: 14),
                        ),
                    if ((item.description['en'] ?? '').isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        item.description['en']!,
                        style: TextStyle(color: t.text, fontSize: 15),
                      ),
                    ],
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      for (final e in body.entries) ...[
                        Text(
                          _languages[e.key] ?? e.key,
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          key: ValueKey('preview-body-${e.key}'),
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: t.surfaceMuted,
                            borderRadius: BorderRadius.circular(
                              AdminTokens.radiusSmall,
                            ),
                          ),
                          child: Text(
                            e.value,
                            textDirection: e.key == 'ur'
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: TextStyle(
                              color: t.text,
                              fontSize: 14,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 8),
                    if (item.url != null)
                      Row(
                        children: [
                          FilledButton.icon(
                            key: const ValueKey('preview-open-link'),
                            onPressed: () async {
                              final ok = await ref.read(linkOpenerProvider)(
                                item.url!,
                              );
                              if (!ok && context.mounted) {
                                showAppSnack(
                                  context,
                                  'The link could not be opened.',
                                  kind: SnackKind.error,
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: const Text('Open link'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.url!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: t.textSubtle,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        'No outside link: this item is our own text.',
                        style: TextStyle(color: t.textSubtle, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String typeLabel(String type) => switch (type) {
  'recitation' => 'Quran recitation',
  'exercise' => 'Exercise',
  'video' => 'Video',
  'music' => 'Music',
  'article' => 'Article',
  'story' => 'Story',
  _ => humanize(type),
};

/// The item's thumbnail (or a calm placeholder). [fill] = cover its box.
class ContentThumb extends ConsumerWidget {
  const ContentThumb(this.c, {super.key, this.fill = false});

  final AdminContent c;
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    Widget box(Widget child) {
      final inner = Container(color: t.accentSoft, child: child);
      if (fill) return inner;
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 80, height: 50, child: inner),
      );
    }

    if (!c.hasThumbnail) {
      return box(
        Center(child: Icon(Icons.image_outlined, color: t.textSubtle)),
      );
    }
    return ref
        .watch(thumbnailProvider(c.id))
        .when(
          loading: () => box(const SizedBox()),
          error: (_, _) => box(
            Center(
              child: Icon(Icons.broken_image_outlined, color: t.textSubtle),
            ),
          ),
          data: (bytes) => box(
            Image.memory(
              bytes,
              key: ValueKey('thumb-image-${c.slug}${fill ? '-big' : ''}'),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
        );
  }
}
