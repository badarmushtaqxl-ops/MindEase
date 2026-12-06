import React from 'react';

interface LogoProps {
  className?: string;
  size?: 'sm' | 'md' | 'lg' | 'xl';
  showText?: boolean;
  showTagline?: boolean;
  light?: boolean;
}

export const MindEaseLogo: React.FC<LogoProps> = ({
  className = '',
  size = 'md',
  showText = true,
  showTagline = false,
  light = false
}) => {
  const iconSizes = {
    sm: 'w-7 h-7',
    md: 'w-10 h-10',
    lg: 'w-14 h-14',
    xl: 'w-24 h-24'
  };

  const titleSizes = {
    sm: 'text-lg',
    md: 'text-xl',
    lg: 'text-2xl',
    xl: 'text-4xl'
  };

  const primaryColor = light ? '#FFFFFF' : '#315F56';
  const leafColor = light ? '#A8C5AE' : '#4FA878';
  const heartColor = light ? '#EAF1E8' : '#315F56';

  return (
    <div className={`flex flex-col items-center select-none ${className}`}>
      <div className="flex items-center gap-3">
        {/* MindEase Head Silhouette with Brain-Heart Swirl & Sprout */}
        <div className={`relative ${iconSizes[size]} transition-transform duration-300 hover:scale-105`}>
          <svg viewBox="0 0 100 100" fill="none" xmlns="http://www.w3.org/2000/svg" className="w-full h-full drop-shadow-sm">
            {/* Soft background glow */}
            <circle cx="50" cy="50" r="42" fill={light ? 'rgba(255,255,255,0.08)' : 'rgba(168,197,174,0.18)'} />
            
            {/* Botanical Leaf Sprout at top back of head */}
            <path
              d="M62 30 C 65 20, 78 18, 82 22 C 84 27, 76 34, 66 32"
              fill={leafColor}
              stroke={primaryColor}
              strokeWidth="2.5"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <path
              d="M66 32 C 72 32, 78 38, 76 44 C 72 47, 65 42, 63 36"
              fill={leafColor}
              stroke={primaryColor}
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            />

            {/* Profile Outline of Human Head */}
            <path
              d="M32 75 C 32 75, 34 68, 34 64 C 34 60, 27 58, 25 54 C 23 50, 26 47, 28 47 C 30 47, 30 43, 27 40 C 24 37, 26 31, 32 26 C 40 20, 56 18, 66 28 C 74 36, 75 50, 68 62 C 64 69, 56 73, 50 75"
              stroke={primaryColor}
              strokeWidth="4"
              strokeLinecap="round"
              strokeLinejoin="round"
            />

            {/* Internal Swirl Brain forming Heart */}
            <path
              d="M60 48 C 62 42, 57 34, 49 34 C 42 34, 38 40, 42 47 C 45 52, 55 58, 55 64 C 55 68, 50 71, 46 70"
              stroke={primaryColor}
              strokeWidth="3.5"
              strokeLinecap="round"
            />

            {/* Heart in Center of Mind */}
            <path
              d="M48 42 C 45 39, 41 41, 41 44 C 41 47, 48 53, 48 53 C 48 53, 55 47, 55 44 C 55 41, 51 39, 48 42 Z"
              fill={heartColor}
              stroke={primaryColor}
              strokeWidth="2"
              strokeLinejoin="round"
            />
          </svg>
        </div>

        {showText && (
          <div className="flex flex-col">
            <span
              className={`font-bold tracking-tight ${titleSizes[size]} ${
                light ? 'text-white' : 'text-[#315F56]'
              }`}
              style={{ fontFamily: "'Plus Jakarta Sans', 'Nunito', sans-serif" }}
            >
              MindEase
            </span>
          </div>
        )}
      </div>

      {showTagline && (
        <div className="mt-3 flex flex-col items-center">
          <p className="text-sm tracking-widest text-[#50776C] font-semibold flex items-center gap-2">
            <span>Breathe</span>
            <span className="w-1 h-1 rounded-full bg-[#A8C5AE]"></span>
            <span>Reflect</span>
            <span className="w-1 h-1 rounded-full bg-[#A8C5AE]"></span>
            <span>Heal</span>
          </p>
          <p className="mt-2 text-xs text-[#7B928C] flex items-center gap-1 font-medium">
            Your Mental Wellness Companion
            <span className="text-[#315F56]">♡</span>
          </p>
        </div>
      )}
    </div>
  );
};
