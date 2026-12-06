// MindEase brand logo, botanical corner decorations and calm illustrations.
// Moved from Umayya's app (legacy/umayya-flutter/lib/widgets/common/
// mindease_illustrations.dart); the drawings are unchanged.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

class MindEaseBrandLogo extends StatelessWidget {
  final double size;
  final bool light;
  final bool showWordmark;
  final bool showTagline;

  const MindEaseBrandLogo({
    super.key,
    this.size = 64,
    this.light = false,
    this.showWordmark = true,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final primary = light ? '#FFFFFF' : '#315F56';
    final leaf = light ? '#A8C5AE' : '#4FA878';
    final heart = light ? '#EAF1E8' : '#315F56';
    final glow = light ? 'rgba(255,255,255,0.10)' : 'rgba(168,197,174,0.22)';

    final svg = '''
<svg viewBox="0 0 100 100" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="50" cy="50" r="42" fill="$glow" />
  <path d="M62 30 C 65 20, 78 18, 82 22 C 84 27, 76 34, 66 32" fill="$leaf" stroke="$primary" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
  <path d="M66 32 C 72 32, 78 38, 76 44 C 72 47, 65 42, 63 36" fill="$leaf" stroke="$primary" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
  <path d="M32 75 C 32 75, 34 68, 34 64 C 34 60, 27 58, 25 54 C 23 50, 26 47, 28 47 C 30 47, 30 43, 27 40 C 24 37, 26 31, 32 26 C 40 20, 56 18, 66 28 C 74 36, 75 50, 68 62 C 64 69, 56 73, 50 75" stroke="$primary" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" />
  <path d="M60 48 C 62 42, 57 34, 49 34 C 42 34, 38 40, 42 47 C 45 52, 55 58, 55 64 C 55 68, 50 71, 46 70" stroke="$primary" stroke-width="3.5" stroke-linecap="round" />
  <path d="M48 42 C 45 39, 41 41, 41 44 C 41 47, 48 53, 48 53 C 48 53, 55 47, 55 44 C 55 41, 51 39, 48 42 Z" fill="$heart" stroke="$primary" stroke-width="2" stroke-linejoin="round" />
</svg>
''';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.string(
          svg,
          width: size,
          height: size,
          semanticsLabel: 'MindEase',
        ),
        if (showWordmark) ...[
          const SizedBox(height: 10),
          Text(
            'MindEase',
            style: TextStyle(
              fontSize: size >= 72 ? 30 : 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              color: light ? Colors.white : AppColors.teal,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.brandBreathe,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: light ? AppColors.tealLight : const Color(0xFF50776C),
                ),
              ),
              _dot(light),
              Text(
                l10n.brandReflect,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: light ? AppColors.tealLight : const Color(0xFF50776C),
                ),
              ),
              _dot(light),
              Text(
                l10n.brandHeal,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: light ? AppColors.tealLight : const Color(0xFF50776C),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dot(bool light) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: light ? Colors.white70 : AppColors.tealLight,
        shape: BoxShape.circle,
      ),
    );
  }
}

class StudentMeditationIllustration extends StatelessWidget {
  final double maxWidth;

  const StudentMeditationIllustration({super.key, this.maxWidth = 240});

  static const _svg = '''
<svg viewBox="0 0 320 280" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="auraGrad" x1="160" y1="40" x2="160" y2="240" gradientUnits="userSpaceOnUse">
      <stop stop-color="#EAF1E8" stop-opacity="0.85" />
      <stop stop-color="#FAF5EC" stop-opacity="0.1" />
    </linearGradient>
    <linearGradient id="bodyGrad" x1="160" y1="130" x2="160" y2="200" gradientUnits="userSpaceOnUse">
      <stop stop-color="#B3CFBA" />
      <stop stop-color="#98B8A0" />
    </linearGradient>
  </defs>
  <circle cx="160" cy="140" r="110" fill="url(#auraGrad)" />
  <ellipse cx="160" cy="235" rx="90" ry="16" fill="#E2EBE2" />
  <path d="M100 210 C 85 180, 80 150, 95 130 C 95 130, 102 165, 108 200" fill="#A8C5AE" opacity="0.85" />
  <path d="M92 180 C 70 170, 72 155, 88 152 C 90 162, 92 172, 92 180" fill="#7FA98B" />
  <path d="M104 150 C 90 135, 96 120, 108 126 C 108 135, 106 142, 104 150" fill="#A8C5AE" />
  <path d="M220 210 C 235 180, 240 150, 225 130 C 225 130, 218 165, 212 200" fill="#A8C5AE" opacity="0.85" />
  <path d="M228 180 C 250 170, 248 155, 232 152 C 230 162, 228 172, 228 180" fill="#7FA98B" />
  <path d="M216 150 C 230 135, 224 120, 212 126 C 212 135, 214 142, 216 150" fill="#A8C5AE" />
  <g transform="translate(100, 70)">
    <circle cx="16" cy="16" r="16" fill="#D5E5D8" opacity="0.9" />
    <path d="M16 12 C 14 9, 10 10.5, 10 13.5 C 10 17, 16 21, 16 21 C 16 21, 22 17, 22 13.5 C 22 10.5, 18 9, 16 12 Z" fill="#315F56" />
  </g>
  <g transform="translate(144, 30)">
    <circle cx="16" cy="16" r="17" fill="#E2EBE2" />
    <path d="M12 16 C 10 14, 11 11, 14 11 C 14.8 11, 15.5 11.4, 16 12 C 16.5 11.4, 17.2 11, 18 11 C 21 11, 22 14, 20 16 C 22 18, 20 21, 18 21 C 17.2 21, 16.5 20.6, 16 20 C 15.5 20.6, 14.8 21, 14 21 C 12 21, 10 18, 12 16 Z" fill="none" stroke="#315F56" stroke-width="1.8" stroke-linecap="round" />
    <path d="M16 12 L 16 20" stroke="#315F56" stroke-width="1.5" />
  </g>
  <g transform="translate(202, 60)">
    <circle cx="16" cy="16" r="16" fill="#D5E5D8" opacity="0.9" />
    <path d="M16 9 C 14 14, 14 19, 16 22 C 18 19, 18 14, 16 9 Z" fill="#315F56" />
    <path d="M16 22 C 12 21, 8 18, 10 14 C 13 15, 15 18, 16 22 Z" fill="#7FA98B" />
    <path d="M16 22 C 20 21, 24 18, 22 14 C 19 15, 17 18, 16 22 Z" fill="#7FA98B" />
  </g>
  <path d="M130 110 C 120 130, 115 170, 125 195 C 132 170, 138 140, 142 120 Z" fill="#6B4638" />
  <path d="M190 110 C 200 130, 205 170, 195 195 C 188 170, 182 140, 178 120 Z" fill="#6B4638" />
  <path d="M115 210 C 125 200, 145 205, 160 205 C 175 205, 195 200, 205 210 C 215 220, 190 230, 160 230 C 130 230, 105 220, 115 210 Z" fill="#FAF5EC" stroke="#D3DDD5" stroke-width="2" />
  <ellipse cx="140" cy="220" rx="20" ry="10" fill="#FFFFFF" />
  <ellipse cx="180" cy="220" rx="20" ry="10" fill="#FFFFFF" />
  <path d="M138 145 C 136 175, 135 195, 145 205 C 155 208, 165 208, 175 205 C 185 195, 184 175, 182 145 Z" fill="url(#bodyGrad)" />
  <path d="M160 168 C 158 165, 154 166, 154 169 C 154 172, 160 176, 160 176 C 160 176, 166 172, 166 169 C 166 166, 162 165, 160 168 Z" fill="#FFFFFF" opacity="0.9" />
  <path d="M138 145 C 130 160, 135 185, 150 195 C 155 197, 165 197, 170 195 C 185 185, 190 160, 182 145" fill="none" stroke="#98B8A0" stroke-width="8" stroke-linecap="round" />
  <ellipse cx="160" cy="195" rx="7" ry="5" fill="#F8D3C5" />
  <rect x="156" y="132" width="8" height="12" fill="#F8D3C5" rx="3" />
  <ellipse cx="160" cy="120" rx="18" ry="20" fill="#F8D3C5" />
  <path d="M152 119 Q 155 122 158 119" stroke="#6B4638" stroke-width="1.8" stroke-linecap="round" fill="none" />
  <path d="M162 119 Q 165 122 168 119" stroke="#6B4638" stroke-width="1.8" stroke-linecap="round" fill="none" />
  <circle cx="150" cy="123" r="3" fill="#F5A89E" opacity="0.5" />
  <circle cx="170" cy="123" r="3" fill="#F5A89E" opacity="0.5" />
  <path d="M158 126 Q 160 128 162 126" stroke="#8C5847" stroke-width="1.5" stroke-linecap="round" fill="none" />
  <path d="M142 112 C 142 98, 178 98, 178 112 C 178 120, 174 125, 170 124 C 166 116, 154 116, 150 124 C 146 125, 142 120, 142 112 Z" fill="#6B4638" />
</svg>
''';

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 320 / 280,
        child: SvgPicture.string(
          _svg,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class SleepingCatIllustration extends StatelessWidget {
  final double maxWidth;

  const SleepingCatIllustration({super.key, this.maxWidth = 270});

  static const _svg = '''
<svg viewBox="0 0 340 220" fill="none" xmlns="http://www.w3.org/2000/svg">
  <line x1="20" y1="190" x2="320" y2="190" stroke="#E6E0D4" stroke-width="2" stroke-dasharray="6 6" />
  <rect x="35" y="174" width="75" height="14" rx="2" fill="#50776C" />
  <rect x="37" y="176" width="71" height="10" fill="#FAF5EC" />
  <rect x="42" y="162" width="65" height="13" rx="2" fill="#879E94" />
  <rect x="44" y="164" width="61" height="9" fill="#FAF5EC" />
  <path d="M52 162 L 56 136 L 90 136 L 94 162 Z" fill="#E8B59E" />
  <rect x="54" y="133" width="38" height="5" rx="1.5" fill="#DFA084" />
  <path d="M73 134 C 73 105, 60 90, 72 75 C 80 90, 77 110, 75 134" fill="#759E83" />
  <path d="M71 125 C 50 115, 38 120, 32 105 C 44 95, 60 110, 71 125" fill="#8BB599" />
  <path d="M75 125 C 95 115, 108 120, 114 105 C 102 95, 86 110, 75 125" fill="#6A9478" />
  <path d="M72 105 C 56 85, 48 65, 40 70 C 45 85, 62 98, 72 105" fill="#9CC5AA" />
  <path d="M74 105 C 90 85, 102 75, 104 65 C 95 75, 84 92, 74 105" fill="#759E83" />
  <path d="M140 145 C 138 142, 134 143, 134 146 C 134 149, 140 153, 140 153 C 140 153, 146 149, 146 146 C 146 143, 142 142, 140 145 Z" fill="#A8C5AE" opacity="0.8" />
  <path d="M152 130 C 150 127, 146 128, 146 131 C 146 134, 152 138, 152 138 C 152 138, 158 134, 158 131 C 158 128, 154 127, 152 130 Z" fill="#A8C5AE" opacity="0.6" />
  <ellipse cx="235" cy="182" rx="72" ry="24" fill="#B3CEBA" />
  <ellipse cx="235" cy="178" rx="66" ry="19" fill="#C4DEC9" />
  <path d="M190 180 Q 200 184 210 182" stroke="#9BB8A2" stroke-width="2" stroke-linecap="round" />
  <path d="M260 182 Q 270 184 280 180" stroke="#9BB8A2" stroke-width="2" stroke-linecap="round" />
  <path d="M225 192 Q 235 195 245 192" stroke="#9BB8A2" stroke-width="2" stroke-linecap="round" />
  <ellipse cx="238" cy="164" rx="35" ry="22" fill="#E8B08B" />
  <path d="M225 158 C 220 172, 240 180, 255 174 C 248 165, 238 160, 225 158 Z" fill="#FDF7EE" />
  <path d="M245 146 C 255 150, 260 160, 256 168 C 250 160, 245 152, 245 146 Z" fill="#D69469" />
  <ellipse cx="204" cy="166" rx="16" ry="14" fill="#E8B08B" />
  <polygon points="196,156 191,144 202,152" fill="#E8B08B" />
  <polygon points="195,154 193,147 199,152" fill="#F8C6BA" />
  <polygon points="208,153 216,143 215,155" fill="#E8B08B" />
  <polygon points="210,153 214,146 213,154" fill="#F8C6BA" />
  <path d="M196 167 Q 199 170 202 167" stroke="#684232" stroke-width="1.5" stroke-linecap="round" fill="none" />
  <path d="M205 167 Q 208 170 211 167" stroke="#684232" stroke-width="1.5" stroke-linecap="round" fill="none" />
  <circle cx="203.5" cy="170.5" r="1.2" fill="#E89B8D" />
  <ellipse cx="220" cy="176" rx="8" ry="5" fill="#FDF7EE" />
  <ellipse cx="232" cy="177" rx="7" ry="5" fill="#FDF7EE" />
  <path d="M272 166 C 278 174, 274 186, 260 186 C 255 186, 252 184, 255 181 C 263 182, 268 176, 265 170 Z" fill="#E8B08B" />
</svg>
''';

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 340 / 220,
        child: SvgPicture.string(
          _svg,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

enum BotanicalCorner { topLeft, topRight, bottomLeft, bottomRight }

class BotanicalCornerDecoration extends StatelessWidget {
  final BotanicalCorner corner;
  final double size;
  final double opacity;

  const BotanicalCornerDecoration({
    super.key,
    required this.corner,
    this.size = 110,
    this.opacity = 0.65,
  });

  static const _svg = '''
<svg viewBox="0 0 120 120" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 5 C 25 35, 50 65, 95 85" stroke="#4F7A6E" stroke-width="2.5" stroke-linecap="round" opacity="0.85" />
  <path d="M20 22 C 10 12, 18 2, 30 6 C 34 16, 28 26, 20 22 Z" fill="#A8C5AE" stroke="#315F56" stroke-width="1.2" />
  <path d="M32 36 C 44 26, 52 32, 50 44 C 40 48, 30 42, 32 36 Z" fill="#7FA98B" stroke="#315F56" stroke-width="1.2" />
  <path d="M48 55 C 38 48, 44 38, 56 42 C 60 52, 54 60, 48 55 Z" fill="#A8C5AE" stroke="#315F56" stroke-width="1.2" />
  <path d="M66 70 C 78 62, 86 68, 84 80 C 74 84, 64 78, 66 70 Z" fill="#87B094" stroke="#315F56" stroke-width="1.2" />
  <path d="M92 84 C 104 84, 110 92, 105 102 C 95 100, 88 92, 92 84 Z" fill="#A8C5AE" stroke="#315F56" stroke-width="1.2" />
</svg>
''';

  @override
  Widget build(BuildContext context) {
    final sx = (corner == BotanicalCorner.topRight ||
            corner == BotanicalCorner.bottomRight)
        ? -1.0
        : 1.0;
    final sy = (corner == BotanicalCorner.bottomLeft ||
            corner == BotanicalCorner.bottomRight)
        ? -1.0
        : 1.0;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scaleX: sx,
          scaleY: sy,
          child: SvgPicture.string(
            _svg,
            width: size,
            height: size,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
