import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';

/// Shown while the app starts (Umayya's splash, onboarding_screens.dart).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              size: 130,
              opacity: 0.7,
            ),
          ),
          const Positioned(
            bottom: 0,
            right: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomRight,
              size: 140,
              opacity: 0.7,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                // The logo fades and rises in gently once.
                child: FadeSlideIn(
                  duration: Motion.slow,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MindEaseBrandLogo(
                        size: 92,
                        showWordmark: true,
                        showTagline: true,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.splashCompanion,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMid,
                        ),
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
