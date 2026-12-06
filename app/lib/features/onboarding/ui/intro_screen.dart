import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/intro_seen.dart';

/// First-launch intro: three pages with Skip + Next (shown only the first
/// time). Page 1 is Umayya's "Good things take time…" transition screen.
class IntroScreen extends ConsumerStatefulWidget {
  const IntroScreen({super.key});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  static const pageCount = 3;
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _done() {
    ref.read(introSeenProvider.notifier).markSeen();
    context.go(AppPaths.login);
  }

  void _next() => _pages.nextPage(
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = _page == pageCount - 1;
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.topLeft,
              size: 125,
              opacity: 0.65,
            ),
          ),
          const Positioned(
            bottom: 0,
            right: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomRight,
              size: 125,
              opacity: 0.65,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: Visibility(
                      visible: !last,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: TextButton(
                        key: const ValueKey('intro-skip'),
                        onPressed: _done,
                        child: Text(l10n.introSkip),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView(
                    key: const ValueKey('intro-pages'),
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      _IntroPage(
                        art: const SleepingCatIllustration(maxWidth: 250),
                        title: l10n.introTitle,
                        body: l10n.introBody,
                        showLogo: true,
                      ),
                      _IntroPage(
                        art: const StudentMeditationIllustration(),
                        title: l10n.intro2Title,
                        body: l10n.intro2Body,
                      ),
                      _IntroPage(
                        art: const _IconArt(Icons.volunteer_activism_outlined),
                        title: l10n.intro3Title,
                        body: l10n.intro3Body,
                        note: l10n.notDiagnosis,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      children: [
                        _Dots(count: pageCount, current: _page),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          key: ValueKey(last ? 'intro-start' : 'intro-next'),
                          label: last ? l10n.introStart : l10n.introNext,
                          onPressed: last ? _done : _next,
                        ),
                      ],
                    ),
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

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.art,
    required this.title,
    required this.body,
    this.showLogo = false,
    this.note,
  });

  final Widget art;
  final String title;
  final String body;
  final bool showLogo;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLogo) ...[
                const MindEaseBrandLogo(
                  size: 52,
                  showWordmark: true,
                  showTagline: true,
                ),
                const SizedBox(height: 18),
              ],
              art,
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textMid,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 14),
                Text(
                  note!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IconArt extends StatelessWidget {
  const _IconArt(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      height: 150,
      decoration: const BoxDecoration(
        color: AppColors.bgGreen,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 72, color: AppColors.teal),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? AppColors.teal : AppColors.tealLight,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
