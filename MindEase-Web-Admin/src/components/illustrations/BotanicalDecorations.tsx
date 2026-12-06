import React from 'react';

export const BotanicalCornerLeaf: React.FC<{
  position?: 'top-left' | 'top-right' | 'bottom-left' | 'bottom-right';
  className?: string;
}> = ({ position = 'top-left', className = '' }) => {
  const rotation = {
    'top-left': 'rotate-0',
    'top-right': 'scale-x-[-1]',
    'bottom-left': 'scale-y-[-1]',
    'bottom-right': 'scale-x-[-1] scale-y-[-1]'
  }[position];

  return (
    <div className={`pointer-events-none select-none ${rotation} ${className}`}>
      <svg width="120" height="120" viewBox="0 0 120 120" fill="none" xmlns="http://www.w3.org/2000/svg">
        {/* Main Stem */}
        <path
          d="M10 5 C 25 35, 50 65, 95 85"
          stroke="#4F7A6E"
          strokeWidth="2.5"
          strokeLinecap="round"
          opacity="0.85"
        />
        {/* Leaf 1 */}
        <path
          d="M20 22 C 10 12, 18 2, 30 6 C 34 16, 28 26, 20 22 Z"
          fill="#A8C5AE"
          stroke="#315F56"
          strokeWidth="1.2"
        />
        {/* Leaf 2 */}
        <path
          d="M32 36 C 44 26, 52 32, 50 44 C 40 48, 30 42, 32 36 Z"
          fill="#7FA98B"
          stroke="#315F56"
          strokeWidth="1.2"
        />
        {/* Leaf 3 */}
        <path
          d="M48 55 C 38 48, 44 38, 56 42 C 60 52, 54 60, 48 55 Z"
          fill="#A8C5AE"
          stroke="#315F56"
          strokeWidth="1.2"
        />
        {/* Leaf 4 */}
        <path
          d="M66 70 C 78 62, 86 68, 84 80 C 74 84, 64 78, 66 70 Z"
          fill="#87B094"
          stroke="#315F56"
          strokeWidth="1.2"
        />
        {/* Tip Leaf */}
        <path
          d="M92 84 C 104 84, 110 92, 105 102 C 95 100, 88 92, 92 84 Z"
          fill="#A8C5AE"
          stroke="#315F56"
          strokeWidth="1.2"
        />
      </svg>
    </div>
  );
};

export const SoftSageBadge: React.FC<{ text: string; category?: string }> = ({ text, category }) => {
  let bg = 'bg-[#EAF1E8] text-[#315F56] border-[#CFDFD3]';
  if (category === 'Moderate') {
    bg = 'bg-[#FAF0E2] text-[#B87A28] border-[#ECD5B8]';
  } else if (category === 'High' || category === 'Severe') {
    bg = 'bg-[#FAECE8] text-[#C95B50] border-[#EFC6BF]';
  }

  return (
    <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold border ${bg}`}>
      {text}
    </span>
  );
};
