import React from 'react';

interface DonutChartProps {
  counts: {
    low: number;
    moderate: number;
    high: number;
  };
  totalLabel?: string;
  className?: string;
}

export const DonutChart: React.FC<DonutChartProps> = ({
  counts,
  totalLabel = 'students',
  className = ''
}) => {
  const total = counts.low + counts.moderate + counts.high;

  // Empty state handling
  if (total === 0) {
    return (
      <div className={`flex flex-col items-center justify-center p-6 text-center rounded-xl bg-[#FAF5EC]/40 border border-dashed border-[#CFDFD3] ${className}`}>
        <div className="w-24 h-24 rounded-full border-4 border-dashed border-[#D5E3DB] flex items-center justify-center mb-3">
          <span className="text-sm font-bold text-[#8EA39C]">0</span>
        </div>
        <p className="text-xs text-[#7B928C] max-w-[220px]">
          Analytics will appear as students start using MindEase.
        </p>
      </div>
    );
  }

  // SVG Geometry for Donut Ring
  const size = 160;
  const strokeWidth = 22;
  const radius = (size - strokeWidth) / 2;
  const center = size / 2;
  const circumference = 2 * Math.PI * radius;

  // Segment percentages
  const lowPct = counts.low / total;
  const modPct = counts.moderate / total;
  const highPct = counts.high / total;

  const lowDash = lowPct * circumference;
  const modDash = modPct * circumference;
  const highDash = highPct * circumference;

  // Rotate starting point from 12 o'clock (-90 deg)
  const lowOffset = 0;
  const modOffset = -lowDash;
  const highOffset = -(lowDash + modDash);

  return (
    <div className={`flex flex-col items-center select-none ${className}`}>
      {/* Donut Graphic */}
      <div className="relative w-40 h-40 flex items-center justify-center">
        <svg viewBox={`0 0 ${size} ${size}`} className="w-full h-full -rotate-90">
          {/* Background circle */}
          <circle
            cx={center}
            cy={center}
            r={radius}
            fill="none"
            stroke="#EAF1E8"
            strokeWidth={strokeWidth}
          />

          {/* Low Stress Arc (Green) */}
          {counts.low > 0 && (
            <circle
              cx={center}
              cy={center}
              r={radius}
              fill="none"
              stroke="#4FA878"
              strokeWidth={strokeWidth}
              strokeDasharray={`${lowDash} ${circumference}`}
              strokeDashoffset={lowOffset}
              className="transition-all duration-700 ease-out"
            />
          )}

          {/* Moderate Stress Arc (Muted Amber) */}
          {counts.moderate > 0 && (
            <circle
              cx={center}
              cy={center}
              r={radius}
              fill="none"
              stroke="#EAB368"
              strokeWidth={strokeWidth}
              strokeDasharray={`${modDash} ${circumference}`}
              strokeDashoffset={modOffset}
              className="transition-all duration-700 ease-out"
            />
          )}

          {/* High Stress Arc (Coral/Soft Purple) */}
          {counts.high > 0 && (
            <circle
              cx={center}
              cy={center}
              r={radius}
              fill="none"
              stroke="#9B7FA9"
              strokeWidth={strokeWidth}
              strokeDasharray={`${highDash} ${circumference}`}
              strokeDashoffset={highOffset}
              className="transition-all duration-700 ease-out"
            />
          )}
        </svg>

        {/* Center Text displaying Total Students */}
        <div className="absolute inset-0 flex flex-col items-center justify-center text-center">
          <span className="text-2xl font-black text-[#2C3E3A] leading-none" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
            {total}
          </span>
          <span className="text-[11px] font-semibold text-[#7B928C] mt-0.5">
            {totalLabel}
          </span>
        </div>
      </div>

      {/* Legend Rows */}
      <div className="mt-4 w-full flex flex-col gap-1.5 px-3">
        <div className="flex items-center justify-between text-xs font-medium">
          <div className="flex items-center gap-2">
            <span className="w-2.5 h-2.5 rounded-full bg-[#4FA878]"></span>
            <span className="text-[#4F6862]">Low</span>
          </div>
          <span className="font-bold text-[#2C3E3A]">{counts.low}</span>
        </div>

        <div className="flex items-center justify-between text-xs font-medium">
          <div className="flex items-center gap-2">
            <span className="w-2.5 h-2.5 rounded-full bg-[#EAB368]"></span>
            <span className="text-[#4F6862]">Moderate</span>
          </div>
          <span className="font-bold text-[#2C3E3A]">{counts.moderate}</span>
        </div>

        <div className="flex items-center justify-between text-xs font-medium">
          <div className="flex items-center gap-2">
            <span className="w-2.5 h-2.5 rounded-full bg-[#9B7FA9]"></span>
            <span className="text-[#4F6862]">High</span>
          </div>
          <span className="font-bold text-[#2C3E3A]">{counts.high}</span>
        </div>
      </div>
    </div>
  );
};
