// lib/screens/onboarding_screens.dart
// MindEase – Splash, Loading, and Transition screens matching the approved
// sage-green and warm-cream visual identity.

import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';
import '../widgets/common/mindease_illustrations.dart';

class MindEaseSplashScreen extends StatelessWidget {
  const MindEaseSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.topLeft,
              size: 130,
              opacity: 0.7,
            ),
          ),
          Positioned(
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
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MindEaseBrandLogo(
                      size: 92,
                      showWordmark: true,
                      showTagline: true,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Your Mental Wellness Companion ♡',
                      textAlign: TextAlign.center,
                      style: TextStyle(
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
        ],
      ),
    );
  }
}

class MindEaseLoadingScreen extends StatelessWidget {
  final String message;

  const MindEaseLoadingScreen({
    super.key,
    this.message = 'Taking a moment for your mind...',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            right: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.topRight,
              size: 115,
              opacity: 0.5,
            ),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomLeft,
              size: 115,
              opacity: 0.5,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MindEaseBrandLogo(
                        size: 44,
                        showWordmark: true,
                      ),
                      const SizedBox(height: 18),
                      const StudentMeditationIllustration(maxWidth: 230),
                      const SizedBox(height: 20),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                          child: LinearProgressIndicator(
                            minHeight: 5,
                            backgroundColor: AppColors.bgGreen,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(AppColors.teal),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        "You're not alone ♡",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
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

class MindEaseTransitionScreen extends StatelessWidget {
  final VoidCallback onGetStarted;

  const MindEaseTransitionScreen({
    super.key,
    required this.onGetStarted,
  });

  @override
  Widget build(BuildContext context) {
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
                      const SizedBox(height: 26),
                      const SleepingCatIllustration(maxWidth: 270),
                      const SizedBox(height: 24),
                      const Text(
                        'Good things take time...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'A gentle, private space to check in with your stress, build daily habits, and connect with campus support.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.textMid,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onGetStarted,
                          icon:
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: const Text(
                            "Let's get started",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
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
