import React from 'react';

interface ActivityBarChartProps {
  data?: number[];
  className?: string;
  countLabel?: string;
}

export const ActivityBarChart: React.FC<ActivityBarChartProps> = ({
  data = [35, 60, 45, 80, 55, 95, 70, 85, 65, 90, 75, 100],
  className = '',
  countLabel = '124 students'
}) => {
  const max = Math.max(...data, 100);

  return (
    <div className={`flex flex-col select-none ${className}`}>
      {/* Mini Bar Histogram matching Admin card */}
      <div className="flex items-end gap-1.5 h-16 w-full pt-2">
        {data.map((val, idx) => {
          const heightPct = Math.max(15, (val / max) * 100);
          return (
            <div
              key={idx}
              className="flex-1 bg-[#D5E4D8] hover:bg-[#87B094] transition-colors rounded-t-sm"
              style={{ height: `${heightPct}%` }}
              title={`Activity score: ${val}`}
            />
          );
        })}
      </div>
      <div className="mt-2 flex items-center justify-between text-xs text-[#7B928C]">
        <span>Recent platform sessions</span>
        <span className="font-bold text-[#315F56]">{countLabel}</span>
      </div>
    </div>
  );
};
