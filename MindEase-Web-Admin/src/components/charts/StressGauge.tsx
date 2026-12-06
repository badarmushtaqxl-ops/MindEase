import React from 'react';
import { StressCategory } from '../../types';

interface StressGaugeProps {
  score: number | null; // 0 to 100, or null for empty state
  category?: StressCategory;
  onTakeAssessment?: () => void;
  className?: string;
}

export const StressGauge: React.FC<StressGaugeProps> = ({
  score,
  category = 'Low',
  onTakeAssessment,
  className = ''
}) => {
  // Semi-circle gauge geometry
  const radius = 80;
  const strokeWidth = 14;
  // Circumference of semi-circle = PI * radius
  const semiCircumference = Math.PI * radius;

  // Calculate arc offset: 0% score = full offset, 100% score = 0 offset
  const normalizedScore = score !== null ? Math.min(100, Math.max(0, score)) : 0;
  const strokeDashoffset = semiCircumference - (normalizedScore / 100) * semiCircumference;

  // Dynamic color based on category
  const getArcColor = () => {
    if (score === null) return '#D2DFD8';
    if (category === 'Low') return '#4FA878';
    if (category === 'Moderate') return '#EAB368';
    return '#E88E83';
  };

  const getCategoryBadgeClass = () => {
    if (category === 'Low') return 'bg-[#EAF1E8] text-[#315F56] border-[#CFDFD3]';
    if (category === 'Moderate') return 'bg-[#FAF0E2] text-[#B87A28] border-[#ECD5B8]';
    return 'bg-[#FAECE8] text-[#C95B50] border-[#EFC6BF]';
  };

  return (
    <div className={`relative flex flex-col items-center select-none ${className}`}>
      {/* Decorative leaf in top-right */}
      <div className="absolute right-2 top-0 pointer-events-none opacity-80">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none">
          <path d="M12 2C6.5 2 2 6.5 2 12C2 17.5 6.5 22 12 22C17.5 22 22 17.5 22 12" stroke="#A8C5AE" strokeWidth="2" strokeLinecap="round" />
          <path d="M12 2C15 7 17 12 22 12" stroke="#4FA878" strokeWidth="1.5" strokeLinecap="round" />
        </svg>
      </div>

      <div className="relative w-[200px] h-[115px] flex items-center justify-center">
        <svg viewBox="0 0 200 120" className="w-full h-full overflow-visible">
          {/* Background Arc */}
          <path
            d="M 20,100 A 80,80 0 0,1 180,100"
            fill="none"
            stroke="#DCE7E1"
            strokeWidth={strokeWidth}
            strokeLinecap="round"
          />

          {/* Active Progress Arc */}
          {score !== null && (
            <path
              d="M 20,100 A 80,80 0 0,1 180,100"
              fill="none"
              stroke={getArcColor()}
              strokeWidth={strokeWidth}
              strokeLinecap="round"
              strokeDasharray={semiCircumference}
              strokeDashoffset={strokeDashoffset}
              style={{
                transition: 'stroke-dashoffset 1.2s cubic-bezier(0.2, 0.8, 0.2, 1), stroke 0.5s ease'
              }}
            />
          )}

          {/* If empty state, show subtle dashed arc */}
          {score === null && (
            <path
              d="M 20,100 A 80,80 0 0,1 180,100"
              fill="none"
              stroke="#A8C5AE"
              strokeWidth="3"
              strokeDasharray="4 6"
              strokeLinecap="round"
              opacity="0.6"
            />
          )}
        </svg>

        {/* Center Score & Category Pill */}
        <div className="absolute top-10 flex flex-col items-center">
          {score !== null ? (
            <>
              <span className="text-4xl font-extrabold text-[#315F56] tracking-tight" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                {score}
              </span>
              <span className={`mt-1 px-3 py-0.5 rounded-full text-xs font-semibold border ${getCategoryBadgeClass()}`}>
                {category}
              </span>
            </>
          ) : (
            <div className="flex flex-col items-center pt-2">
              <span className="text-2xl font-bold text-[#8EA39C]">--</span>
              <span className="text-xs text-[#8EA39C] font-medium mt-1">Not assessed</span>
            </div>
          )}
        </div>
      </div>

      {/* Supporting disclaimer or Action */}
      {score !== null ? (
        <p className="mt-2 text-xs text-[#7B928C] text-center font-medium">
          General support, not a medical diagnosis.
        </p>
      ) : (
        <div className="mt-2 flex flex-col items-center">
          <p className="text-xs text-[#7B928C] text-center mb-2">
            Let's understand how you're feeling today.
          </p>
          {onTakeAssessment && (
            <button
              onClick={onTakeAssessment}
              className="px-4 py-1.5 bg-[#315F56] hover:bg-[#264A43] text-white text-xs font-semibold rounded-full shadow-sm transition-transform active:scale-95"
            >
              Take 2-min Stress Check
            </button>
          )}
        </div>
      )}
    </div>
  );
};
