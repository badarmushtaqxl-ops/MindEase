import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/brand.dart';

/// The frame of every admin page before sign-in (login, new password, link
/// pages). Wide window: a calm green brand panel on the left (one gold line,
/// the botanical corner) and the form card on the right. Narrow: the card.
class AdminAuthFrame extends StatelessWidget {
  const AdminAuthFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.icon,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// A big icon above the title (message pages); null = the logo.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = FadeSlideIn(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AdminTokens.radius),
          border: Border.all(color: t.border),
          boxShadow: t.shadowFor(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: icon == null
                  ? const MindEaseBrandLogo(size: 56)
                  : PopIn(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: t.accentSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: t.accent, size: 30),
                      ),
                    ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: t.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: t.textMuted, height: 1.4),
            ),
            const SizedBox(height: 26),
            ...children,
          ],
        ),
      ),
    );
    return Scaffold(
      backgroundColor: t.canvas,
      body: LayoutBuilder(
        builder: (context, c) {
          final form = Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: card,
            ),
          );
          if (c.maxWidth < 900) return form;
          return Row(
            children: [
              const Expanded(flex: 5, child: _BrandPanel()),
              Expanded(flex: 6, child: form),
            ],
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      color: t.sidebar,
      child: Stack(
        children: [
          const Positioned(
            right: 0,
            bottom: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomRight,
              size: 220,
              opacity: 0.18,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 56, 56, 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: t.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const MindEaseBrandLogo(size: 36),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'MindEase',
                      style: TextStyle(
                        color: t.sidebarText,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(width: 44, height: 3, color: t.gold),
                const SizedBox(height: 18),
                Text(
                  'Admin portal',
                  style: TextStyle(
                    color: t.sidebarText,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Text(
                    'Approve counselors, look after the content library and '
                    'see how MindEase is used — in counts only, never one '
                    "student's private data.",
                    style: TextStyle(
                      color: t.sidebarTextMuted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                Text(
                  'COMSATS University Islamabad, Wah Campus',
                  style: TextStyle(color: t.sidebarTextMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Error / note box under an admin form.
class AdminFormMessage extends StatelessWidget {
  const AdminFormMessage(this.text, {super.key, this.good = false});

  final String text;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FadeSlideIn(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: good ? t.successSoft : t.dangerSoft,
          borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              good ? Icons.check_circle_outline : Icons.info_outline_rounded,
              size: 20,
              color: good ? t.accent : t.danger,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: good ? t.text : t.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
