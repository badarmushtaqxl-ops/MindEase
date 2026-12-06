import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/intro_seen.dart';

/// First-launch intro ("Good things take time…"), Umayya's transition screen.
class IntroScreen extends ConsumerWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MindEaseBrandLogo(
                        size: 52,
                        showWordmark: true,
                        showTagline: true,
                      ),
                      const SizedBox(height: 22),
                      const SleepingCatIllustration(maxWidth: 270),
                      const SizedBox(height: 22),
                      Text(
                        l10n.introTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.introBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.textMid,
                        ),
                      ),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        key: const ValueKey('intro-start'),
                        label: l10n.introStart,
                        onPressed: () {
                          ref.read(introSeenProvider.notifier).markSeen();
                          context.go(AppPaths.login);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
