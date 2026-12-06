import React from 'react';
import {
  Smartphone,
  Layout,
  Users,
  Database,
  PlayCircle,
  LogIn
} from 'lucide-react';

export type ViewMode =
  | 'onboarding'
  | 'auth'
  | 'admin'
  | 'student'
  | 'counsellor';

interface HeaderControlsProps {
  currentView: ViewMode;
  onSelectView: (view: ViewMode) => void;
  onOpenSettings: () => void;
}

export const HeaderControls: React.FC<HeaderControlsProps> = ({
  currentView,
  onSelectView,
  onOpenSettings
}) => {
  return (
    <header className="sticky top-0 z-50 bg-[#315F56] text-white border-b border-[#244740] px-4 py-2.5 shadow-md select-none">
      <div className="max-w-7xl mx-auto flex flex-wrap items-center justify-between gap-3">
        {/* Brand & Platform Architecture Label */}
        <div className="flex items-center gap-3">
          <div className="flex items-center gap-2">
            <span className="font-extrabold text-base tracking-tight text-white" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
              MindEase
            </span>
            <span className="hidden sm:inline-block text-[11px] bg-white/10 text-[#A8C5AE] px-2.5 py-0.5 rounded-full font-semibold">
              Mental Wellness System
            </span>
          </div>
        </div>

        {/* Platform View Switcher */}
        <div className="flex items-center gap-1.5 bg-[#254A43] p-1 rounded-2xl overflow-x-auto max-w-full">
          {/* Admin Web Portal */}
          <button
            onClick={() => onSelectView('admin')}
            className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 shrink-0 ${
              currentView === 'admin'
                ? 'bg-[#A8C5AE] text-[#1E3B35] shadow-xs'
                : 'text-[#C5D8CF] hover:text-white hover:bg-white/10'
            }`}
          >
            <Layout size={14} />
            <span>Admin Portal (Web)</span>
          </button>

          {/* Student Mobile App */}
          <button
            onClick={() => onSelectView('student')}
            className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 shrink-0 ${
              currentView === 'student'
                ? 'bg-[#A8C5AE] text-[#1E3B35] shadow-xs'
                : 'text-[#C5D8CF] hover:text-white hover:bg-white/10'
            }`}
          >
            <Smartphone size={14} />
            <span>Student App (Mobile)</span>
          </button>

          {/* Counsellor Mobile App */}
          <button
            onClick={() => onSelectView('counsellor')}
            className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 shrink-0 ${
              currentView === 'counsellor'
                ? 'bg-[#A8C5AE] text-[#1E3B35] shadow-xs'
                : 'text-[#C5D8CF] hover:text-white hover:bg-white/10'
            }`}
          >
            <Users size={14} />
            <span>Counsellor App (Mobile)</span>
          </button>

          {/* Opening / Onboarding Flow */}
          <button
            onClick={() => onSelectView('onboarding')}
            className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 shrink-0 ${
              currentView === 'onboarding'
                ? 'bg-[#A8C5AE] text-[#1E3B35] shadow-xs'
                : 'text-[#C5D8CF] hover:text-white hover:bg-white/10'
            }`}
          >
            <PlayCircle size={14} />
            <span>App Onboarding</span>
          </button>

          {/* Sign In / Register */}
          <button
            onClick={() => onSelectView('auth')}
            className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 shrink-0 ${
              currentView === 'auth'
                ? 'bg-[#A8C5AE] text-[#1E3B35] shadow-xs'
                : 'text-[#C5D8CF] hover:text-white hover:bg-white/10'
            }`}
          >
            <LogIn size={14} />
            <span>Authentication</span>
          </button>
        </div>

        {/* Database & Supabase Schema */}
        <div className="flex items-center gap-2">
          <button
            onClick={onOpenSettings}
            className="flex items-center gap-1.5 px-3 py-1.5 rounded-xl text-xs font-bold bg-[#A8C5AE] hover:bg-[#97B89E] text-[#1E3B35] shadow-xs transition-colors"
          >
            <Database size={14} />
            <span className="hidden sm:inline">Supabase</span>
            <span>Schema</span>
          </button>
        </div>
      </div>
    </header>
  );
};
