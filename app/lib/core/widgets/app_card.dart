import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// White rounded card with a soft border and shadow, as in the design.
/// [selected] gives the mint "chosen" look (role selector, answer buttons).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.selected = false,
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusCard);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1F3F36),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TweenAnimationBuilder<Color?>(
        // The "chosen" mint fades in instead of jumping.
        tween: ColorTween(
          end: color ?? (selected ? AppColors.mint : AppColors.surface),
        ),
        duration: Motion.of(context, Motion.fast),
        builder: (context, fill, child) => Material(
          color: fill,
          animationDuration: Motion.of(context, Motion.fast),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? AppColors.mintBorder : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
