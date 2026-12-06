import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/topic_labels.dart';
import '../../../core/widgets/section_label.dart';
import '../state/content_providers.dart';
import 'content_widgets.dart';

/// "Suggested for you" (M6): by the latest level and the last week's diary
/// topics (the backend chooses). Shown under the result.
class SuggestedContent extends ConsumerWidget {
  const SuggestedContent({super.key, this.max = 3});

  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(suggestionsProvider).value;
    if (list == null || list.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('suggested-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.contentSuggested),
        for (final s in list.take(max))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ContentCard(
              item: s.item,
              badge: switch (s.reason) {
                'topic' when s.topic != null => l10n.contentForTopic(
                  topicLabel(l10n, s.topic!),
                ),
                'level' => l10n.contentForLevel,
                _ => null,
              },
            ),
          ),
      ],
    );
  }
}
