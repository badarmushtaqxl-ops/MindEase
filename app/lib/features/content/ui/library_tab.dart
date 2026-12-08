import 'dart:async';

import '../../../core/motion/motion.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../data/content_api.dart';
import '../state/content_providers.dart';
import 'content_widgets.dart';

/// The Library tab (Umayya's content_library_screen): breathing first, a
/// search box, filters by type and favourites, then the items.
class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key});

  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => ref.read(libraryFilterProvider.notifier).search(q),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(libraryFilterProvider);
    final items = ref.watch(libraryItemsProvider);
    final notifier = ref.read(libraryFilterProvider.notifier);

    Widget chip(String key, String label, bool selected, VoidCallback onTap) =>
        ChoiceChip(
          key: ValueKey('filter-$key'),
          label: Text(label),
          selected: selected,
          selectedColor: AppColors.teal,
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppColors.textDark,
          ),
          showCheckmark: false,
          onSelected: (_) => onTap(),
        );

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(libraryItemsProvider),
      child: ListView(
        padding: AppTheme.pagePadding,
        children: [
          AppCard(
            key: const ValueKey('library-breathing'),
            color: AppColors.teal,
            onTap: () => context.push(AppPaths.breathing),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.air_rounded, color: Colors.white, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeBreathing,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        l10n.homeBreathingSub,
                        style: TextStyle(
                          color: Colors.white.withAlpha(210),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('library-search'),
            controller: _search,
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.contentSearch,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              chip(
                'all',
                l10n.contentAll,
                filter.type == null && !filter.favourites,
                () => notifier.setType(null),
              ),
              chip(
                'favourites',
                l10n.contentFavourites,
                filter.favourites,
                notifier.showFavourites,
              ),
              for (final t in ContentType.values)
                chip(
                  t.name,
                  typeLabel(l10n, t),
                  filter.type == t,
                  () => notifier.setType(t),
                ),
            ],
          ),
          const SizedBox(height: 12),
          items.when(
            loading: () => const SkeletonList(count: 4),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(libraryItemsProvider),
            ),
            data: (list) => list.isEmpty
                ? EmptyView(
                    key: const ValueKey('library-empty'),
                    icon: filter.favourites
                        ? Icons.favorite_outline_rounded
                        : Icons.search_off_rounded,
                    message: filter.favourites
                        ? l10n.contentNoFavourites
                        : l10n.contentNone,
                  )
                : Column(
                    children: [
                      // Cards rise in one after another (first six only).
                      for (final (i, it) in list.indexed)
                        FadeSlideIn(
                          key: ValueKey('card-in-${it.id}'),
                          delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ContentCard(item: it),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
