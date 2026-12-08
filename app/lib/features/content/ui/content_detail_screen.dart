import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/links.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../data/content_api.dart';
import '../state/content_providers.dart';
import 'content_widgets.dart';

/// One library item: text, open / start, favourite, and the optional
/// "how stressed before and after?" rating (1–10).
class ContentDetailScreen extends ConsumerWidget {
  const ContentDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = ref.watch(contentItemProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.contentDetailTitle),
        actions: [
          if (item.value case final it?)
            IconButton(
              key: const ValueKey('content-favourite'),
              tooltip: it.isFavourite
                  ? l10n.contentUnfavourite
                  : l10n.contentFavourite,
              // The heart pops when it fills; it just fades when emptied.
              icon: AnimatedSwitcher(
                duration: Motion.of(context, Motion.slow),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, a) => ScaleTransition(
                  scale: Tween(begin: 0.6, end: 1.0).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: Icon(
                  it.isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_outline_rounded,
                  key: ValueKey(it.isFavourite),
                  color: AppColors.red,
                ),
              ),
              onPressed: () => _toggleFavourite(context, ref, it),
            ),
        ],
      ),
      body: item.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(contentItemProvider(id)),
        ),
        data: (it) => _Body(item: it),
      ),
    );
  }

  Future<void> _toggleFavourite(
    BuildContext context,
    WidgetRef ref,
    ContentItem it,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(contentApiProvider).setFavourite(it.id, !it.isFavourite);
      ref.invalidate(contentItemProvider(id));
      ref.invalidate(libraryItemsProvider);
    } on ApiException {
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.contentFavouriteFailed,
          kind: SnackKind.error,
        );
      }
    }
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.item});

  final ContentItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final (icon, fg, bg) = typeStyle(item.type);
    final desc = itemText(context, item.description);
    final body = itemText(context, item.body);
    final inApp = item.appRoute == 'breathing-478';
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: fg, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(itemText(context, item.title), style: text.titleLarge),
                  Text(
                    '${typeLabel(l10n, item.type)} · '
                    '${l10n.contentMinutes(item.durationMinutes)}',
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (desc.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(desc, style: text.bodyLarge),
        ],
        if (body.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: SelectableText(body, style: text.bodyMedium),
          ),
        ],
        if (item.avgImprovement case final avg? when avg > 0) ...[
          const SizedBox(height: 10),
          Text(
            l10n.contentAvgImprovement(avg.toStringAsFixed(1)),
            style: const TextStyle(fontSize: 13, color: AppColors.green),
          ),
        ],
        const SizedBox(height: 16),
        if (inApp)
          PrimaryButton(
            key: const ValueKey('content-start'),
            label: l10n.contentStart,
            onPressed: () => context.push(AppPaths.breathing),
          )
        else if (item.url != null)
          OutlinedButton.icon(
            key: const ValueKey('content-open'),
            icon: const Icon(Icons.open_in_new_rounded),
            label: Text(l10n.contentOpen),
            onPressed: () async {
              final ok = await ref.read(linkOpenerProvider)(item.url!);
              if (!ok && context.mounted) {
                showAppSnack(
                  context,
                  l10n.contentOpenFailed,
                  kind: SnackKind.error,
                );
              }
            },
          ),
        const SizedBox(height: 16),
        _RatingCard(
          onSave: (before, after) =>
              ref.read(contentApiProvider).rate(item.id, before, after),
        ),
      ],
    );
  }
}

/// Before / after stress rating (optional, 1–10), saved once per use.
class _RatingCard extends StatefulWidget {
  const _RatingCard({required this.onSave});

  final Future<RatingResult> Function(int before, int after) onSave;

  @override
  State<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<_RatingCard> {
  int? _before;
  int? _after;
  bool _busy = false;
  RatingResult? _saved;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final r = await widget.onSave(_before!, _after!);
      setState(() => _saved = r);
    } on ApiException {
      if (mounted) {
        showAppSnack(
          context,
          AppLocalizations.of(context).ratingFailed,
          kind: SnackKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RatingPanel(
      before: _before,
      after: _after,
      busy: _busy,
      saved: _saved,
      onBefore: (v) => setState(() => _before = v),
      onAfter: (v) => setState(() => _after = v),
      onSave: _save,
    );
  }
}

/// The rating card's look, shared with the breathing screen.
class RatingPanel extends StatelessWidget {
  const RatingPanel({
    super.key,
    required this.before,
    required this.after,
    required this.busy,
    required this.saved,
    required this.onBefore,
    required this.onAfter,
    required this.onSave,
  });

  final int? before;
  final int? after;
  final bool busy;
  final RatingResult? saved;
  final ValueChanged<int> onBefore;
  final ValueChanged<int> onAfter;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = saved;
    return AppCard(
      key: const ValueKey('rating-card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.ratingTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          Text(
            l10n.ratingHelp,
            style: const TextStyle(fontSize: 12, color: AppColors.textMid),
          ),
          const SizedBox(height: 10),
          if (s != null)
            Text(
              s.before > s.after
                  ? l10n.ratingSavedBetter(s.before, s.after)
                  : l10n.ratingSaved(s.before, s.after),
              key: const ValueKey('rating-saved'),
              style: const TextStyle(color: AppColors.green),
            )
          else ...[
            StressRatingSlider(
              sliderKey: 'rating-before',
              label: l10n.ratingBefore,
              value: before,
              onChanged: onBefore,
            ),
            const SizedBox(height: 8),
            StressRatingSlider(
              sliderKey: 'rating-after',
              label: l10n.ratingAfter,
              value: after,
              onChanged: onAfter,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const ValueKey('rating-save'),
              onPressed: before == null || after == null || busy
                  ? null
                  : onSave,
              child: Text(l10n.ratingSave),
            ),
          ],
        ],
      ),
    );
  }
}
