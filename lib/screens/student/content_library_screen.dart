// lib/screens/student/content_library_screen.dart
// MindEase – Module 6: Personalized Wellness Library, Favourites, Detail & Before/After Ratings

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../services/recommendation_service.dart';
import '../../theme/app_theme.dart';
import 'breathing_screen.dart';

class ContentLibraryScreen extends StatefulWidget {
  final String stressCategory; // 'Low' | 'Moderate' | 'High'
  final bool asStandalonePage;

  const ContentLibraryScreen({
    super.key,
    required this.stressCategory,
    this.asStandalonePage = false,
  });

  @override
  State<ContentLibraryScreen> createState() => _ContentLibraryScreenState();
}

class _ContentLibraryScreenState extends State<ContentLibraryScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedType = 'all';
  String _selectedLanguage = 'all';
  bool _refreshing = false;

  static const _types = [
    'all',
    'favourites',
    'music',
    'story',
    'video',
    'recitation',
    'exercise',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> _availableLanguages(AppState state) {
    final langs = state.contentItems
        .where((c) => c.isActive && c.language.trim().isNotEmpty)
        .map((c) => c.language.trim())
        .toSet()
        .toList()
      ..sort();
    return ['all', ...langs];
  }

  List<String> _latestFactors(AppState state) {
    final uid = state.currentUser?.id;
    for (final a in state.assessments) {
      if (uid == null || a.studentId == uid) {
        if (a.factors.isNotEmpty) return a.factors;
      }
    }
    return const [];
  }

  Future<void> _refresh(AppState state) async {
    setState(() => _refreshing = true);
    await state.refreshContentLibrary();
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState();
    final body = AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final items = RecommendationService.rankContent(
          items: state.contentItems,
          stressCategory: widget.stressCategory,
          stressFactors: _latestFactors(state),
          myRatings: state.myRatings,
          studentId: state.currentUser?.id,
          categoryFilter: _selectedType,
          languageFilter: _selectedLanguage,
          searchQuery: _searchCtrl.text,
        );
        final languages = _availableLanguages(state);
        final loadError = state.loadErrors['content'];
        final activeIds = state.contentItems
            .where((c) => c.isActive)
            .map((c) => c.id)
            .toSet();
        final unavailableFavCount =
            state.favouriteIds.where((id) => !activeIds.contains(id)).length;

        return RefreshIndicator(
          onRefresh: () => _refresh(state),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Quick 4-7-8 Breathing Card -> opens animated screen
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const Breathing478Screen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bgGreen,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.borderGreen),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.teal,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.air,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quick Calm: 4-7-8 Breathing',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.teal,
                              ),
                            ),
                            Text(
                              'Tap to start guided Inhale 4s • Hold 7s • Exhale 8s',
                              style: TextStyle(
                                  fontSize: 11, color: Color(0xFF617B74)),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.play_circle_fill,
                          color: AppColors.teal, size: 28),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Personalized guidance banner (non-clinical)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RECOMMENDED FOR ${widget.stressCategory.toUpperCase()} STRESS',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      RecommendationService.supportiveGuidanceFor(
                          widget.stressCategory),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMid),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Search bar
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: 'Search music, stories, videos, exercises...',
                  hintStyle:
                      const TextStyle(fontSize: 12, color: AppColors.textGray),
                  prefixIcon:
                      const Icon(Icons.search, size: 18, color: AppColors.teal),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close,
                              size: 16, color: AppColors.textGray),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.borderLight),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.borderLight),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.teal),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Category Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _types.map((t) {
                    final active = _selectedType == t;
                    final label = t == 'favourites'
                        ? 'Favourites'
                        : t[0].toUpperCase() + t.substring(1);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : AppColors.textMid,
                          ),
                        ),
                        selected: active,
                        selectedColor: AppColors.teal,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.borderLight),
                        onSelected: (_) => setState(() => _selectedType = t),
                      ),
                    );
                  }).toList(),
                ),
              ),

              if (languages.length > 2) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: languages.map((lang) {
                      final active = _selectedLanguage == lang;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            lang == 'all' ? 'All Languages' : lang,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color:
                                  active ? AppColors.teal : AppColors.textMid,
                            ),
                          ),
                          selected: active,
                          selectedColor: AppColors.bgGreen,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.borderLight),
                          onSelected: (_) =>
                              setState(() => _selectedLanguage = lang),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              if (_selectedType == 'favourites' && unavailableFavCount > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$unavailableFavCount saved item(s) are no longer published in the library.',
                    style:
                        const TextStyle(fontSize: 11, color: Color(0xFF9B684B)),
                  ),
                ),
              ],

              if (_refreshing)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.teal),
                  ),
                )
              else if (loadError != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.redBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Text(
                        loadError,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.redText),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () => _refresh(state),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: const Text(
                    'No published wellness content matches your search or filter.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMid),
                  ),
                )
              else
                ...items.map((item) => _contentCard(context, state, item)),

              if (state.myRatings.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildActivityHistory(state),
              ],
            ],
          ),
        );
      },
    );

    if (widget.asStandalonePage) {
      return Scaffold(
        backgroundColor: AppColors.bgCream,
        appBar: AppBar(
          title: const Text('Recommended Content'),
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
        ),
        body: body,
      );
    }
    return body;
  }

  Widget _contentCard(BuildContext context, AppState state, ContentItem item) {
    final hasThumb =
        item.thumbnail != null && item.thumbnail!.trim().startsWith('http');
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ContentDetailScreen(item: item)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasThumb
                  ? Image.network(
                      item.thumbnail!,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallbackIconBox(item.type),
                    )
                  : _fallbackIconBox(item.type),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.type.toUpperCase()} • ${item.language} • ${item.durationMinutes} min',
                    style:
                        const TextStyle(fontSize: 10, color: AppColors.textMid),
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textGray),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                item.isFavourite ? Icons.favorite : Icons.favorite_border,
                color: item.isFavourite ? AppColors.red : AppColors.textGray,
                size: 20,
              ),
              onPressed: () async {
                try {
                  await state.toggleFavourite(item.id);
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not update favourites right now.'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackIconBox(String type) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.bgGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(_typeIcon(type), color: AppColors.teal, size: 22),
    );
  }

  Widget _buildActivityHistory(AppState state) {
    final itemById = {for (final c in state.contentItems) c.id: c};
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR ACTIVITY FEEDBACK HISTORY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          ...state.myRatings.take(8).map((r) {
            final title = itemById[r.contentId]?.title ?? 'Wellness Activity';
            final diff = r.beforeRating - r.afterRating;
            final diffLabel = diff > 0
                ? 'Improved by $diff'
                : diff == 0
                    ? 'Steady'
                    : 'Up by ${diff.abs()}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark),
                    ),
                  ),
                  Text(
                    '${r.beforeRating}/5 → ${r.afterRating}/5 ($diffLabel)',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'music':
        return Icons.music_note_outlined;
      case 'story':
        return Icons.auto_stories_outlined;
      case 'video':
        return Icons.ondemand_video_outlined;
      case 'recitation':
        return Icons.graphic_eq;
      default:
        return Icons.self_improvement;
    }
  }
}

class ContentDetailScreen extends StatefulWidget {
  final ContentItem item;

  const ContentDetailScreen({super.key, required this.item});

  @override
  State<ContentDetailScreen> createState() => _ContentDetailScreenState();
}

class _ContentDetailScreenState extends State<ContentDetailScreen> {
  int _before = 3;
  int _after = 2;
  bool _activityCompleted = false;
  bool _saving = false;
  bool _saved = false;
  String? _mediaError;
  String? _saveError;

  Future<void> _openUrl() async {
    final raw = widget.item.url.trim();
    final uri = Uri.tryParse(raw);
    if (raw.isEmpty ||
        uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http')) {
      setState(() {
        _mediaError = 'This activity does not have a valid media link yet.';
      });
      return;
    }
    setState(() => _mediaError = null);
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        setState(() {
          _mediaError = 'Could not open this media link on your device.';
        });
      } else if (mounted) {
        setState(() => _activityCompleted = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _mediaError = 'Could not open this media link on your device.';
        });
      }
    }
  }

  Future<void> _saveRating() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await AppState().saveActivityRating(
        contentId: widget.item.id,
        beforeRating: _before,
        afterRating: _after,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Could not save your rating. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState();
    final item = widget.item;
    final hasThumb =
        item.thumbnail != null && item.thumbnail!.trim().startsWith('http');
    final drop = _before - _after;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final isFav = state.favouriteIds.contains(item.id);
        return Scaffold(
          backgroundColor: AppColors.bgCream,
          appBar: AppBar(
            title: Text(item.title),
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: isFav ? 'Remove from favourites' : 'Add to favourites',
                icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
                onPressed: () => state.toggleFavourite(item.id),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasThumb) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          item.thumbnail!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.teal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.type.toUpperCase()} • ${item.language} • ${item.durationMinutes} min',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMid),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        item.description,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textDark),
                      ),
                    ],
                    if (_mediaError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _mediaError!,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.redText),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openUrl,
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Open Activity'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _activityCompleted = true),
                          child: Text(
                              _activityCompleted ? 'Completed ✓' : 'Mark Done'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Before & After Stress Rating (1–5)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '1 = Very relaxed • 2 = Relaxed • 3 = Neutral • 4 = Stressed • 5 = Very stressed',
                      style: TextStyle(fontSize: 10, color: AppColors.textMid),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Before activity: $_before (${stressRatingScaleLabel(_before)})',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    _ratingSelector(
                      value: _before,
                      activeColor: AppColors.red,
                      onSelect: (v) => setState(() {
                        _before = v;
                        _saved = false;
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'After activity: $_after (${stressRatingScaleLabel(_after)})',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    _ratingSelector(
                      value: _after,
                      activeColor: AppColors.green,
                      onSelect: (v) => setState(() {
                        _after = v;
                        _saved = false;
                      }),
                    ),
                    if (_saveError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _saveError!,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.redText),
                      ),
                    ],
                    if (_saved) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.bgGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Saved! Before: $_before (${stressRatingScaleLabel(_before)}) → '
                          'After: $_after (${stressRatingScaleLabel(_after)}) • '
                          '${drop > 0 ? 'Improved by $drop' : drop == 0 ? 'No change' : 'Higher by ${drop.abs()}'}',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.teal),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveRating,
                        child: Text(
                          _saving
                              ? 'Saving Feedback...'
                              : _saved
                                  ? 'Feedback Saved'
                                  : 'Save Stress Rating',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _ratingSelector({
    required int value,
    required Color activeColor,
    required ValueChanged<int> onSelect,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [1, 2, 3, 4, 5].map((n) {
          final selected = value == n;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(n),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? activeColor : AppColors.bgCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? activeColor : AppColors.borderLight,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$n',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : AppColors.textDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
