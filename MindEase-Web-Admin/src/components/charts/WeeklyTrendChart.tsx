import React from 'react';

interface WeeklyTrendChartProps {
  data: number[]; // Array of 7 values (Mon - Sun)
  days?: string[];
  height?: number;
  showAxes?: boolean;
  color?: string;
  fillColor?: string;
  className?: string;
  emptyMessage?: string;
}

export const WeeklyTrendChart: React.FC<WeeklyTrendChartProps> = ({
  data,
  days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  height = 140,
  showAxes = false,
  color = '#315F56',
  fillColor = '#A8C5AE',
  className = '',
  emptyMessage = 'Your progress will appear here as you complete your assessments.'
}) => {
  const isAllZero = data.length === 0 || data.every((val) => val === 0);

  if (isAllZero) {
    return (
      <div className={`flex flex-col items-center justify-center p-6 text-center rounded-xl bg-[#FAF5EC]/50 border border-dashed border-[#CFDFD3] ${className}`} style={{ minHeight: `${height}px` }}>
        <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="#A8C5AE" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="mb-2">
          <path d="M3 3v18h18" />
          <path d="m19 9-5 5-4-4-3 3" strokeDasharray="3 3" />
        </svg>
        <p className="text-xs text-[#7B928C] max-w-[240px] leading-relaxed">
          {emptyMessage}
        </p>
      </div>
    );
  }

  // Chart dimensions & scaling
  const width = 500;
  const paddingLeft = showAxes ? 40 : 16;
  const paddingRight = 16;
  const paddingTop = 20;
  const paddingBottom = showAxes ? 35 : 20;

  const chartWidth = width - paddingLeft - paddingRight;
  const chartHeight = height - paddingTop - paddingBottom;

  const maxValue = showAxes ? 100 : Math.max(...data, 80);
  const minValue = 0;

  const points = data.map((val, idx) => {
    const x = paddingLeft + (idx / (data.length - 1)) * chartWidth;
    const y = paddingTop + chartHeight - ((val - minValue) / (maxValue - minValue)) * chartHeight;
    return { x, y, val };
  });

  // Create smooth bezier curve string
  const createCurvedPath = (pts: { x: number; y: number }[]) => {
    if (pts.length < 2) return '';
    let d = `M ${pts[0].x} ${pts[0].y}`;
    for (let i = 0; i < pts.length - 1; i++) {
      const p0 = pts[i];
      const p1 = pts[i + 1];
      const cpX = (p0.x + p1.x) / 2;
      d += ` C ${cpX} ${p0.y}, ${cpX} ${p1.y}, ${p1.x} ${p1.y}`;
    }
    return d;
  };

  const linePath = createCurvedPath(points);
  const areaPath = `${linePath} L ${points[points.length - 1].x} ${paddingTop + chartHeight} L ${points[0].x} ${paddingTop + chartHeight} Z`;

  return (
    <div className={`w-full overflow-hidden select-none ${className}`}>
      <svg viewBox={`0 0 ${width} ${height}`} className="w-full h-auto overflow-visible">
        <defs>
          <linearGradient id={`trendGrad-${color.replace('#', '')}`} x1="0" y1="0" x2="0" y2="1">
            <stop stopColor={fillColor} stopOpacity="0.45" />
            <stop stopColor="#FAF5EC" stopOpacity="0.05" />
          </linearGradient>
        </defs>

        {/* Optional Grid Lines & Y-Axis Labels */}
        {showAxes && (
          <g opacity="0.6">
            {[0, 25, 50, 75, 100].map((tick) => {
              const y = paddingTop + chartHeight - ((tick - minValue) / (maxValue - minValue)) * chartHeight;
              return (
                <g key={tick}>
                  <line x1={paddingLeft} y1={y} x2={width - paddingRight} y2={y} stroke="#E2EBE5" strokeWidth="1" strokeDasharray="3 3" />
                  <text x={paddingLeft - 8} y={y + 3} textAnchor="end" fontSize="10" fill="#8EA39C" fontFamily="'Nunito', sans-serif">
                    {tick}
                  </text>
                </g>
              );
            })}
          </g>
        )}

        {/* Area Gradient Fill */}
        <path d={areaPath} fill={`url(#trendGrad-${color.replace('#', '')})`} />

        {/* Main Smooth Line */}
        <path
          d={linePath}
          fill="none"
          stroke={color}
          strokeWidth="2.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        {/* Data Point Dots with Outer Halo */}
        {points.map((pt, idx) => (
          <g key={idx} className="transition-transform duration-200 hover:scale-125 origin-center">
            <circle cx={pt.x} cy={pt.y} r="5" fill="#FAF5EC" stroke={color} strokeWidth="2.5" />
            <circle cx={pt.x} cy={pt.y} r="2" fill={color} />
          </g>
        ))}

        {/* X-Axis Day Labels */}
        {days.map((day, idx) => {
          const x = paddingLeft + (idx / (days.length - 1)) * chartWidth;
          const y = height - (showAxes ? 12 : 5);
          return (
            <text
              key={day}
              x={x}
              y={y}
              textAnchor="middle"
              fontSize={showAxes ? '11' : '10'}
              fontWeight="600"
              fill="#7B928C"
              fontFamily="'Nunito', sans-serif"
            >
              {day}
            </text>
          );
        })}
      </svg>
    </div>
  );
};
