import React from 'react';

export const SleepingCatArt: React.FC<{ className?: string }> = ({ className = '' }) => {
  return (
    <div className={`relative flex items-center justify-center select-none ${className}`}>
      <svg viewBox="0 0 340 220" fill="none" xmlns="http://www.w3.org/2000/svg" className="w-full max-w-[320px] h-auto">
        {/* Floor Line */}
        <line x1="20" y1="190" x2="320" y2="190" stroke="#E6E0D4" strokeWidth="2" strokeDasharray="6 6" />

        {/* Potted Houseplant on Books (Left Side) */}
        {/* Bottom Book */}
        <rect x="35" y="174" width="75" height="14" rx="2" fill="#50776C" />
        <rect x="37" y="176" width="71" height="10" fill="#FAF5EC" />
        {/* Top Book */}
        <rect x="42" y="162" width="65" height="13" rx="2" fill="#879E94" />
        <rect x="44" y="164" width="61" height="9" fill="#FAF5EC" />

        {/* Terracotta Pot */}
        <path d="M52 162 L 56 136 L 90 136 L 94 162 Z" fill="#E8B59E" />
        <rect x="54" y="133" width="38" height="5" rx="1.5" fill="#DFA084" />

        {/* Lush Green Leaves */}
        {/* Leaf 1 Center */}
        <path d="M73 134 C 73 105, 60 90, 72 75 C 80 90, 77 110, 75 134" fill="#759E83" />
        {/* Leaf 2 Left */}
        <path d="M71 125 C 50 115, 38 120, 32 105 C 44 95, 60 110, 71 125" fill="#8BB599" />
        {/* Leaf 3 Right */}
        <path d="M75 125 C 95 115, 108 120, 114 105 C 102 95, 86 110, 75 125" fill="#6A9478" />
        {/* Leaf 4 High Left */}
        <path d="M72 105 C 56 85, 48 65, 40 70 C 45 85, 62 98, 72 105" fill="#9CC5AA" />
        {/* Leaf 5 High Right */}
        <path d="M74 105 C 90 85, 102 75, 104 65 C 95 75, 84 92, 74 105" fill="#759E83" />

        {/* Floating Mini Hearts */}
        <path d="M140 145 C 138 142, 134 143, 134 146 C 134 149, 140 153, 140 153 C 140 153, 146 149, 146 146 C 146 143, 142 142, 140 145 Z" fill="#A8C5AE" opacity="0.8" />
        <path d="M152 130 C 150 127, 146 128, 146 131 C 146 134, 152 138, 152 138 C 152 138, 158 134, 158 131 C 158 128, 154 127, 152 130 Z" fill="#A8C5AE" opacity="0.6" />

        {/* Soft Sage Round Floor Cushion (Right Side) */}
        <ellipse cx="235" cy="182" rx="72" ry="24" fill="#B3CEBA" />
        <ellipse cx="235" cy="178" rx="66" ry="19" fill="#C4DEC9" />

        {/* Cushion Tufting Details */}
        <path d="M190 180 Q 200 184 210 182" stroke="#9BB8A2" strokeWidth="2" strokeLinecap="round" />
        <path d="M260 182 Q 270 184 280 180" stroke="#9BB8A2" strokeWidth="2" strokeLinecap="round" />
        <path d="M225 192 Q 235 195 245 192" stroke="#9BB8A2" strokeWidth="2" strokeLinecap="round" />

        {/* Sleeping Ginger/Cream Cat Curled Up */}
        {/* Cat Body */}
        <ellipse cx="238" cy="164" rx="35" ry="22" fill="#E8B08B" />
        {/* Cream Belly & Patches */}
        <path d="M225 158 C 220 172, 240 180, 255 174 C 248 165, 238 160, 225 158 Z" fill="#FDF7EE" />
        {/* Ginger Patches on Back */}
        <path d="M245 146 C 255 150, 260 160, 256 168 C 250 160, 245 152, 245 146 Z" fill="#D69469" />

        {/* Cat Head */}
        <ellipse cx="204" cy="166" rx="16" ry="14" fill="#E8B08B" />
        {/* Cat Ears */}
        <polygon points="196,156 191,144 202,152" fill="#E8B08B" />
        <polygon points="195,154 193,147 199,152" fill="#F8C6BA" />
        <polygon points="208,153 216,143 215,155" fill="#E8B08B" />
        <polygon points="210,153 214,146 213,154" fill="#F8C6BA" />

        {/* Closed Peaceful Eyes & Nose */}
        <path d="M196 167 Q 199 170 202 167" stroke="#684232" strokeWidth="1.5" strokeLinecap="round" fill="none" />
        <path d="M205 167 Q 208 170 211 167" stroke="#684232" strokeWidth="1.5" strokeLinecap="round" fill="none" />
        <circle cx="203.5" cy="170.5" r="1.2" fill="#E89B8D" />

        {/* Front Paws Tucked In */}
        <ellipse cx="220" cy="176" rx="8" ry="5" fill="#FDF7EE" />
        <ellipse cx="232" cy="177" rx="7" ry="5" fill="#FDF7EE" />

        {/* Curled Tail */}
        <path d="M272 166 C 278 174, 274 186, 260 186 C 255 186, 252 184, 255 181 C 263 182, 268 176, 265 170 Z" fill="#E8B08B" />
      </svg>
    </div>
  );
};
