import React from 'react';

interface PastelHillsProps {
  className?: string;
  variant?: 'wide' | 'compact' | 'mini';
  showSun?: boolean;
}

export const PastelHillsArt: React.FC<PastelHillsProps> = ({
  className = '',
  variant = 'wide',
  showSun = true
}) => {
  const height = variant === 'mini' ? 'h-16' : variant === 'compact' ? 'h-24' : 'h-36';

  return (
    <div className={`relative w-full ${height} overflow-hidden rounded-2xl select-none ${className}`}>
      <svg
        viewBox="0 0 600 200"
        preserveAspectRatio="none"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
        className="w-full h-full"
      >
        <defs>
          <linearGradient id="skyGrad" x1="300" y1="0" x2="300" y2="200" gradientUnits="userSpaceOnUse">
            <stop stopColor="#F8EDE1" stopOpacity="0.9" />
            <stop stopColor="#EBF2EB" stopOpacity="0.4" />
          </linearGradient>
          <linearGradient id="hill1Grad" x1="0" y1="120" x2="600" y2="200" gradientUnits="userSpaceOnUse">
            <stop stopColor="#D5E4D8" />
            <stop stopColor="#BFD6C3" />
          </linearGradient>
          <linearGradient id="hill2Grad" x1="0" y1="150" x2="600" y2="200" gradientUnits="userSpaceOnUse">
            <stop stopColor="#A8C5AE" />
            <stop stopColor="#87AA90" />
          </linearGradient>
          <linearGradient id="hill3Grad" x1="0" y1="170" x2="600" y2="200" gradientUnits="userSpaceOnUse">
            <stop stopColor="#5E8A7E" />
            <stop stopColor="#436F64" />
          </linearGradient>
          <radialGradient id="sunGrad" cx="300" cy="110" r="50" gradientUnits="userSpaceOnUse">
            <stop stopColor="#F9D49E" />
            <stop stopColor="#F5B86B" stopOpacity="0.8" />
            <stop stopColor="#FAF5EC" stopOpacity="0" />
          </radialGradient>
        </defs>

        {/* Sky Background */}
        <rect width="600" height="200" fill="url(#skyGrad)" />

        {/* Rising Warm Sun */}
        {showSun && (
          <g>
            <circle cx="300" cy="110" r="46" fill="url(#sunGrad)" />
            <circle cx="300" cy="110" r="24" fill="#F8C77F" opacity="0.9" />
            {/* Subtle Sun Rays */}
            <line x1="300" y1="70" x2="300" y2="60" stroke="#F5B86B" strokeWidth="2" strokeLinecap="round" opacity="0.7" />
            <line x1="330" y1="80" x2="338" y2="72" stroke="#F5B86B" strokeWidth="2" strokeLinecap="round" opacity="0.7" />
            <line x1="345" y1="105" x2="355" y2="105" stroke="#F5B86B" strokeWidth="2" strokeLinecap="round" opacity="0.7" />
            <line x1="270" y1="80" x2="262" y2="72" stroke="#F5B86B" strokeWidth="2" strokeLinecap="round" opacity="0.7" />
            <line x1="255" y1="105" x2="245" y2="105" stroke="#F5B86B" strokeWidth="2" strokeLinecap="round" opacity="0.7" />
          </g>
        )}

        {/* Layer 1: Distant Soft Mist Mountains */}
        <path
          d="M0 135 Q 120 100 240 125 T 480 115 Q 540 125 600 130 L 600 200 L 0 200 Z"
          fill="url(#hill1Grad)"
          opacity="0.8"
        />

        {/* Pine Trees on Distant Ridge */}
        <g opacity="0.45" fill="#436F64">
          <polygon points="450,115 446,126 454,126" />
          <polygon points="460,113 456,126 464,126" />
          <polygon points="472,116 468,127 476,127" />
          <polygon points="180,122 176,132 184,132" />
          <polygon points="190,120 186,132 194,132" />
        </g>

        {/* Layer 2: Mid-Ground Rolling Hills */}
        <path
          d="M0 155 Q 150 130 320 150 T 600 145 L 600 200 L 0 200 Z"
          fill="url(#hill2Grad)"
          opacity="0.9"
        />

        {/* Pine Trees on Mid Ridge */}
        <g opacity="0.6" fill="#315F56">
          <polygon points="480,140 475,156 485,156" />
          <polygon points="492,136 487,156 497,156" />
          <polygon points="505,142 500,158 510,158" />
          <polygon points="518,145 514,160 522,160" />
        </g>

        {/* Layer 3: Foreground Serene Slope */}
        <path
          d="M0 178 Q 180 160 360 176 T 600 170 L 600 200 L 0 200 Z"
          fill="url(#hill3Grad)"
          opacity="0.95"
        />
      </svg>
    </div>
  );
};
