import React from 'react';

export const StudentMeditationArt: React.FC<{ className?: string }> = ({ className = '' }) => {
  return (
    <div className={`relative flex items-center justify-center select-none ${className}`}>
      <svg viewBox="0 0 320 280" fill="none" xmlns="http://www.w3.org/2000/svg" className="w-full max-w-[280px] h-auto">
        <defs>
          <linearGradient id="auraGrad" x1="160" y1="40" x2="160" y2="240" gradientUnits="userSpaceOnUse">
            <stop stopColor="#EAF1E8" stopOpacity="0.8" />
            <stop stopColor="#FAF5EC" stopOpacity="0.1" />
          </linearGradient>
          <linearGradient id="bodyGrad" x1="160" y1="130" x2="160" y2="200" gradientUnits="userSpaceOnUse">
            <stop stopColor="#B3CFBA" />
            <stop stopColor="#98B8A0" />
          </linearGradient>
        </defs>

        {/* Soft Aura & Background Elements */}
        <circle cx="160" cy="140" r="110" fill="url(#auraGrad)" />
        <ellipse cx="160" cy="235" rx="90" ry="16" fill="#E2EBE2" />

        {/* Botanical Plants on Left & Right */}
        {/* Left Foliage */}
        <path d="M100 210 C 85 180, 80 150, 95 130 C 95 130, 102 165, 108 200" fill="#A8C5AE" opacity="0.85" />
        <path d="M92 180 C 70 170, 72 155, 88 152 C 90 162, 92 172, 92 180" fill="#7FA98B" />
        <path d="M104 150 C 90 135, 96 120, 108 126 C 108 135, 106 142, 104 150" fill="#A8C5AE" />

        {/* Right Foliage */}
        <path d="M220 210 C 235 180, 240 150, 225 130 C 225 130, 218 165, 212 200" fill="#A8C5AE" opacity="0.85" />
        <path d="M228 180 C 250 170, 248 155, 232 152 C 230 162, 228 172, 228 180" fill="#7FA98B" />
        <path d="M216 150 C 230 135, 224 120, 212 126 C 212 135, 214 142, 216 150" fill="#A8C5AE" />

        {/* Floating Icons with subtle animated feel */}
        {/* Heart Icon (Left) */}
        <g transform="translate(100, 70)">
          <circle cx="16" cy="16" r="16" fill="#D5E5D8" opacity="0.9" />
          <path d="M16 12 C 14 9, 10 10.5, 10 13.5 C 10 17, 16 21, 16 21 C 16 21, 22 17, 22 13.5 C 22 10.5, 18 9, 16 12 Z" fill="#315F56" />
        </g>

        {/* Brain Icon (Center Top) */}
        <g transform="translate(144, 30)">
          <circle cx="16" cy="16" r="17" fill="#E2EBE2" />
          <path d="M12 16 C 10 14, 11 11, 14 11 C 14.8 11, 15.5 11.4, 16 12 C 16.5 11.4, 17.2 11, 18 11 C 21 11, 22 14, 20 16 C 22 18, 20 21, 18 21 C 17.2 21, 16.5 20.6, 16 20 C 15.5 20.6, 14.8 21, 14 21 C 12 21, 10 18, 12 16 Z" fill="none" stroke="#315F56" strokeWidth="1.8" strokeLinecap="round" />
          <path d="M16 12 L 16 20" stroke="#315F56" strokeWidth="1.5" />
        </g>

        {/* Lotus Icon (Right Top) */}
        <g transform="translate(202, 60)">
          <circle cx="16" cy="16" r="16" fill="#D5E5D8" opacity="0.9" />
          {/* Lotus Petals */}
          <path d="M16 9 C 14 14, 14 19, 16 22 C 18 19, 18 14, 16 9 Z" fill="#315F56" />
          <path d="M16 22 C 12 21, 8 18, 10 14 C 13 15, 15 18, 16 22 Z" fill="#7FA98B" />
          <path d="M16 22 C 20 21, 24 18, 22 14 C 19 15, 17 18, 16 22 Z" fill="#7FA98B" />
        </g>

        {/* Sparkles */}
        <path d="M100 48 Q 103 48 103 45 Q 103 48 106 48 Q 103 48 103 51 Q 103 48 100 48" fill="#A8C5AE" />
        <path d="M225 100 Q 228 100 228 97 Q 228 100 231 100 Q 228 100 228 103 Q 228 100 225 100" fill="#EAB368" />

        {/* Meditating Student */}
        {/* Hair - Back Layer */}
        <path d="M130 110 C 120 130, 115 170, 125 195 C 132 170, 138 140, 142 120 Z" fill="#6B4638" />
        <path d="M190 110 C 200 130, 205 170, 195 195 C 188 170, 182 140, 178 120 Z" fill="#6B4638" />

        {/* Cross-legged Pants / Lower Body */}
        <path d="M115 210 C 125 200, 145 205, 160 205 C 175 205, 195 200, 205 210 C 215 220, 190 230, 160 230 C 130 230, 105 220, 115 210 Z" fill="#FAF5EC" stroke="#D3DDD5" strokeWidth="2" />
        <ellipse cx="140" cy="220" rx="20" ry="10" fill="#FFFFFF" />
        <ellipse cx="180" cy="220" rx="20" ry="10" fill="#FFFFFF" />

        {/* Mint Sweater / Torso */}
        <path d="M138 145 C 136 175, 135 195, 145 205 C 155 208, 165 208, 175 205 C 185 195, 184 175, 182 145 Z" fill="url(#bodyGrad)" />
        {/* Heart on sweater */}
        <path d="M160 168 C 158 165, 154 166, 154 169 C 154 172, 160 176, 160 176 C 160 176, 166 172, 166 169 C 166 166, 162 165, 160 168 Z" fill="#FFFFFF" opacity="0.9" />

        {/* Arms folded softly in lap */}
        <path d="M138 145 C 130 160, 135 185, 150 195 C 155 197, 165 197, 170 195 C 185 185, 190 160, 182 145" fill="none" stroke="#98B8A0" strokeWidth="8" strokeLinecap="round" />
        {/* Gentle hands */}
        <ellipse cx="160" cy="195" rx="7" ry="5" fill="#F8D3C5" />

        {/* Neck */}
        <rect x="156" y="132" width="8" height="12" fill="#F8D3C5" rx="3" />

        {/* Head / Face */}
        <ellipse cx="160" cy="120" rx="18" ry="20" fill="#F8D3C5" />

        {/* Closed Peaceful Eyes & Smile */}
        <path d="M152 119 Q 155 122 158 119" stroke="#6B4638" strokeWidth="1.8" strokeLinecap="round" fill="none" />
        <path d="M162 119 Q 165 122 168 119" stroke="#6B4638" strokeWidth="1.8" strokeLinecap="round" fill="none" />
        {/* Soft Cheeks */}
        <circle cx="150" cy="123" r="3" fill="#F5A89E" opacity="0.5" />
        <circle cx="170" cy="123" r="3" fill="#F5A89E" opacity="0.5" />
        {/* Gentle smile */}
        <path d="M158 126 Q 160 128 162 126" stroke="#8C5847" strokeWidth="1.5" strokeLinecap="round" fill="none" />

        {/* Hair - Front Waves */}
        <path d="M142 112 C 142 98, 178 98, 178 112 C 178 120, 174 125, 170 124 C 166 116, 154 116, 150 124 C 146 125, 142 120, 142 112 Z" fill="#6B4638" />
      </svg>
    </div>
  );
};
