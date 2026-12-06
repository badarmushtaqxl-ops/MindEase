import React, { useState, useEffect } from 'react';
import {
  LayoutDashboard,
  FileText,
  Users,
  Flag,
  Calendar,
  Activity,
  LogOut,
  Bell,
  ShieldCheck,
  TrendingUp,
  UserCheck,
  AlertTriangle,
  ArrowRight,
  Sparkles,
  RefreshCw,
  Search,
  Menu,
  X
} from 'lucide-react';
import { MindEaseLogo } from '../illustrations/MindEaseLogo';
import { PastelHillsArt } from '../illustrations/PastelHillsArt';
import { WeeklyTrendChart } from '../charts/WeeklyTrendChart';
import { DonutChart } from '../charts/DonutChart';
import { ActivityBarChart } from '../charts/ActivityBarChart';
import { ContentManager } from './ContentManager';
import {
  AppState,
  toggleUserActive,
  setReportedPostStatus,
  updateUserRole,
  syncWithSupabase,
  adminUpdateAppointmentStatus
} from '../../services/storage';
import { loadContent, subscribeToContent, getContentLoadState, reloadContent } from '../../services/contentStore';
import {
  fetchAdminStressDistribution,
  fetchAdminDailyActive,
  fetchAdminActiveStudents,
  fetchAdminContentStats
} from '../../services/realDb';

interface AdminDashboardProps {
  state: AppState;
  onLogout: () => void;
}

const toDailySeries = (rows: { day: string; students: number }[], days: number): number[] => {
  const values = new Map(rows.map((row) => [row.day.slice(0, 10), row.students]));
  const today = new Date();
  return Array.from({ length: days }, (_, index) => {
    const date = new Date(today.getFullYear(), today.getMonth(), today.getDate() - (days - index - 1));
    const key = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
    return values.get(key) ?? 0;
  });
};

export const AdminDashboard: React.FC<AdminDashboardProps> = ({
  state,
  onLogout
}) => {
  const [activeTab, setActiveTab] = useState<'dashboard' | 'content' | 'accounts' | 'reported' | 'appointments' | 'activity'>('dashboard');
  const [rpcDist, setRpcDist] = useState<{ low: number; moderate: number; high: number } | null>(null);
  const [rpcDaily7, setRpcDaily7] = useState<number[] | null>(null);
  const [rpcDaily30, setRpcDaily30] = useState<number[] | null>(null);
  const [rpcActiveStudents, setRpcActiveStudents] = useState<number | null>(null);
  const [rpcContentStats, setRpcContentStats] = useState<Map<string, { avg: number; count: number }>>(new Map());
  const [rpcLoading, setRpcLoading] = useState(true);
  const [rpcError, setRpcError] = useState<string | null>(null);
  const [refreshing, setRefreshing] = useState(false);
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const [nowMs, setNowMs] = useState(() => Date.now());
  const [allContent, setAllContent] = useState(() => loadContent());
  const contentLoadState = getContentLoadState();

  // Filters & pagination for Accounts, Reports, Appointments, Activity
  const [accountSearch, setAccountSearch] = useState('');
  const [accountRoleFilter, setAccountRoleFilter] = useState<'all' | 'student' | 'counsellor' | 'admin'>('all');
  const [accountStatusFilter, setAccountStatusFilter] = useState<'all' | 'active' | 'disabled'>('all');
  const [accountPage, setAccountPage] = useState(1);

  const [reportFilter, setReportFilter] = useState<'all' | 'open' | 'reviewed' | 'dismissed'>('all');
  const [reportNotes, setReportNotes] = useState<Record<string, string>>({});

  const [aptSearch, setAptSearch] = useState('');
  const [aptStatusFilter, setAptStatusFilter] = useState<'all' | 'pending' | 'confirmed' | 'completed' | 'cancelled'>('all');
  const [aptPage, setAptPage] = useState(1);

  const [logSearch, setLogSearch] = useState('');
  const [logCategoryFilter, setLogCategoryFilter] = useState<'all' | 'auth' | 'assessment' | 'appointment' | 'system'>('all');
  const [logPage, setLogPage] = useState(1);

  const PAGE_SIZE = 10;

  useEffect(() => subscribeToContent(() => setAllContent(loadContent())), []);

  const loadAggregates = async (showLoading = true) => {
    if (showLoading) setRpcLoading(true);
    try {
      const [dist, d7, d30, activeCount, cStats] = await Promise.all([
        fetchAdminStressDistribution(),
        fetchAdminDailyActive(7),
        fetchAdminDailyActive(30),
        fetchAdminActiveStudents(7),
        fetchAdminContentStats()
      ]);
      setRpcDist(dist);
      setRpcDaily7(toDailySeries(d7, 7));
      setRpcDaily30(toDailySeries(d30, 30));
      setRpcActiveStudents(activeCount);
      setRpcContentStats(cStats);
      setNowMs(Date.now());
      setRpcError(null);
    } catch (error) {
      console.error('Admin aggregate loading failed:', error);
      setRpcError('Some institutional summary metrics could not be loaded. Please retry.');
    } finally {
      setRpcLoading(false);
    }
  };

  useEffect(() => {
    let active = true;
    void Promise.all([
      fetchAdminStressDistribution(),
      fetchAdminDailyActive(7),
      fetchAdminDailyActive(30),
      fetchAdminActiveStudents(7),
      fetchAdminContentStats()
    ])
      .then(([dist, d7, d30, activeCount, cStats]) => {
        if (!active) return;
        setRpcDist(dist);
        setRpcDaily7(toDailySeries(d7, 7));
        setRpcDaily30(toDailySeries(d30, 30));
        setRpcActiveStudents(activeCount);
        setRpcContentStats(cStats);
        setNowMs(Date.now());
        setRpcError(null);
      })
      .catch((error) => {
        if (!active) return;
        console.error('Admin aggregate loading failed:', error);
        setRpcError('Some institutional summary metrics could not be loaded. Please retry.');
      })
      .finally(() => {
        if (active) setRpcLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const handleRefreshAll = async () => {
    setRefreshing(true);
    await Promise.all([syncWithSupabase(), loadAggregates(), reloadContent()]);
    setRefreshing(false);
  };

  const students = state.users.filter((u) => u.role === 'student');
  const counsellors = state.users.filter((u) => u.role === 'counsellor');
  const totalStudents = students.length;
  const activeAccountStudents = students.filter((u) => u.isActive !== false).length;
  const totalCounsellors = counsellors.length;
  const activeCounsellors = counsellors.filter((u) => u.isActive !== false).length;
  const pendingCounsellors = counsellors.filter((u) => u.isActive === false).length;

  const activeThisWeek = rpcActiveStudents;
  const activeLabel = rpcLoading ? 'Loading' : rpcError ? 'Unavailable' : activeThisWeek == null ? 'Not enough data' : String(activeThisWeek);
  const openReportedCount = state.reportedPosts.filter((r) => r.status === 'open').length;
  const publishedContentCount = allContent.filter((c) => c.isActive !== false).length;

  const totalAppointmentsCount = state.appointments.length;
  const pendingAppointmentsCount = state.appointments.filter((a) => a.status === 'pending').length;
  const confirmedAppointmentsCount = state.appointments.filter((a) => a.status === 'confirmed').length;
  const completedAppointmentsCount = state.appointments.filter((a) => a.status === 'completed').length;
  const upcomingAppointmentsCount = state.appointments.filter((a) =>
    (a.status === 'pending' || a.status === 'confirmed') &&
    Boolean(a.scheduledAt) && Date.parse(a.scheduledAt!) >= nowMs
  ).length;

  const anonymousTotals = rpcDist ?? { low: 0, moderate: 0, high: 0 };

  // The chart receives only aggregate daily counts. Missing days are zero,
  // never filled from individual student records or fabricated demo values.
  const weeklyTrendData = rpcDaily7 ?? [];
  const barChartData = rpcDaily30 ?? weeklyTrendData;
  const barTotalLabel = rpcLoading ? 'Loading' : rpcError ? 'Unavailable' : activeThisWeek == null ? 'Not enough data' : `${activeThisWeek} active`;

  const topContentItems = [...allContent]
    .map((item) => {
      const stats = rpcContentStats.get(item.id);
      const avgImprovement = stats && stats.count >= 3 ? stats.avg : 0;
      return {
        ...item,
        avgImprovement
      };
    })
    .sort((a, b) => b.avgImprovement - a.avgImprovement)
    .slice(0, 5);

  return (
    <div className="flex h-screen w-full bg-[#FAF5EC] overflow-hidden select-none font-sans">
      {/* Mobile Sidebar Drawer */}
      {mobileNavOpen && (
        <div className="fixed inset-0 z-40 flex md:hidden">
          <div
            className="fixed inset-0 bg-black/40"
            onClick={() => setMobileNavOpen(false)}
          />
          <aside className="relative w-64 max-w-[80vw] bg-[#315F56] text-white flex flex-col justify-between p-5 shadow-2xl z-50">
            <div>
              <div className="flex items-center justify-between pb-6 border-b border-white/10">
                <div className="flex items-center gap-3">
                  <MindEaseLogo size="sm" light={true} showText={false} />
                  <div>
                    <h1 className="text-xl font-extrabold tracking-tight text-white leading-none" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                      MindEase
                    </h1>
                    <span className="text-[11px] font-medium text-[#A8C5AE] tracking-wider uppercase mt-1 block">
                      Admin portal
                    </span>
                  </div>
                </div>
                <button
                  onClick={() => setMobileNavOpen(false)}
                  aria-label="Close navigation menu"
                  className="p-1.5 rounded-lg text-[#C5D8CF] hover:bg-white/10 hover:text-white"
                >
                  <X size={18} />
                </button>
              </div>
              <nav className="mt-6 space-y-1.5">
                {(['dashboard', 'content', 'accounts', 'reported', 'appointments', 'activity'] as const).map((tab) => {
                  const labels: Record<typeof tab, string> = {
                    dashboard: 'Dashboard',
                    content: 'Content',
                    accounts: 'Accounts',
                    reported: 'Reported posts',
                    appointments: 'Appointments',
                    activity: 'Activity log'
                  };
                  return (
                    <button
                      key={tab}
                      onClick={() => {
                        setActiveTab(tab);
                        setMobileNavOpen(false);
                      }}
                      className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                        activeTab === tab
                          ? 'bg-white/15 text-white shadow-xs'
                          : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
                      }`}
                    >
                      <span>{labels[tab]}</span>
                      {tab === 'accounts' && (
                        <span className="text-[10px] bg-[#A8C5AE]/20 text-[#A8C5AE] px-2 py-0.5 rounded-full font-bold">
                          {totalStudents}
                        </span>
                      )}
                      {tab === 'reported' && openReportedCount > 0 && (
                        <span className="text-[10px] bg-[#E88E83] text-white px-2 py-0.5 rounded-full font-bold">
                          {openReportedCount}
                        </span>
                      )}
                    </button>
                  );
                })}
              </nav>
            </div>
            <button
              onClick={() => { if (confirm('Log out of MindEase?')) onLogout(); }}
              className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-xs font-semibold text-[#EAF1E8] hover:bg-white/10 transition-colors"
            >
              <LogOut size={16} />
              <span>Log out</span>
            </button>
          </aside>
        </div>
      )}

      {/* 1. FIXED LEFT SIDEBAR (Desktop md+) */}
      <aside className="hidden md:flex w-64 bg-[#315F56] text-white flex-col justify-between p-5 shrink-0 shadow-xl z-20">
        <div>
          {/* Brand Logo & Admin Portal Label */}
          <div className="flex items-center gap-3 pb-6 border-b border-white/10">
            <MindEaseLogo size="sm" light={true} showText={false} />
            <div>
              <h1 className="text-xl font-extrabold tracking-tight text-white leading-none" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                MindEase
              </h1>
              <span className="text-[11px] font-medium text-[#A8C5AE] tracking-wider uppercase mt-1 block">
                Admin portal
              </span>
            </div>
          </div>

          {/* Navigation Links */}
          <nav className="mt-6 space-y-1.5">
            <button
              onClick={() => setActiveTab('dashboard')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'dashboard'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <LayoutDashboard size={18} className={activeTab === 'dashboard' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Dashboard</span>
            </button>

            <button
              onClick={() => setActiveTab('content')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'content'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <FileText size={18} className={activeTab === 'content' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Content</span>
            </button>

            <button
              onClick={() => setActiveTab('accounts')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'accounts'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <Users size={18} className={activeTab === 'accounts' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Accounts</span>
              <span className="ml-auto text-[10px] bg-[#A8C5AE]/20 text-[#A8C5AE] px-2 py-0.5 rounded-full font-bold">
                {totalStudents}
              </span>
            </button>

            <button
              onClick={() => setActiveTab('reported')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'reported'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <Flag size={18} className={activeTab === 'reported' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Reported posts</span>
              {openReportedCount > 0 && (
                <span className="ml-auto text-[10px] bg-[#E88E83] text-white px-2 py-0.5 rounded-full font-bold">
                  {openReportedCount}
                </span>
              )}
            </button>

            <button
              onClick={() => setActiveTab('appointments')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'appointments'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <Calendar size={18} className={activeTab === 'appointments' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Appointments</span>
            </button>

            <button
              onClick={() => setActiveTab('activity')}
              className={`w-full flex items-center gap-3 px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all ${
                activeTab === 'activity'
                  ? 'bg-white/15 text-white shadow-xs'
                  : 'text-[#C5D8CF] hover:bg-white/10 hover:text-white'
              }`}
            >
              <Activity size={18} className={activeTab === 'activity' ? 'text-[#A8C5AE]' : 'text-current'} />
              <span>Activity log</span>
            </button>
          </nav>
        </div>

        {/* Sidebar Footer: Admin Profile & Logout */}
        <div className="pt-4 border-t border-white/10">
          <div className="flex items-center gap-2.5 mb-3 px-1">
            <div className="w-8 h-8 rounded-full bg-[#A8C5AE] text-[#315F56] font-bold text-xs flex items-center justify-center shrink-0">
              {(state.currentUser?.name || 'Admin').slice(0, 2).toUpperCase()}
            </div>
            <div className="truncate">
              <p className="text-xs font-bold text-white truncate">{state.currentUser?.name || 'Administrator'}</p>
              <p className="text-[11px] text-[#A8C5AE] truncate">{state.currentUser?.email || 'admin@mindease.edu'}</p>
            </div>
          </div>
          <button
            onClick={() => { if (confirm('Log out of MindEase?')) onLogout(); }}
            className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-xs font-semibold text-[#EAF1E8] hover:bg-white/10 transition-colors"
          >
            <LogOut size={16} />
            <span>Log out</span>
          </button>
        </div>
      </aside>

      {/* 2. MAIN ADMIN CONTENT AREA (Web Platform) */}
      <main className="flex-1 flex flex-col h-full overflow-y-auto bg-[#FAF5EC]">
        {/* Top Header */}
        <header className="sticky top-0 z-10 bg-[#FAF5EC]/90 backdrop-blur-md px-4 sm:px-8 py-4 sm:py-5 flex items-center justify-between gap-3 border-b border-[#E8E2D5]">
          <div className="flex items-center gap-3 min-w-0">
            <button
              onClick={() => setMobileNavOpen(true)}
              aria-label="Open navigation menu"
              className="md:hidden p-2 rounded-xl bg-white border border-[#E2EBE5] text-[#315F56] hover:bg-[#EAF1E8] shrink-0"
            >
              <Menu size={18} />
            </button>
            <div className="w-10 h-10 rounded-2xl bg-[#F6E8DC] flex items-center justify-center text-[#EAB368] shadow-xs">
              <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <circle cx="12" cy="12" r="4" />
                <path d="M12 2v2" />
                <path d="M12 20v2" />
                <path d="m4.93 4.93 1.41 1.41" />
                <path d="m17.66 17.66 1.41 1.41" />
                <path d="M2 12h2" />
                <path d="M20 12h2" />
                <path d="m6.34 17.66-1.41 1.41" />
                <path d="m19.07 4.93-1.41 1.41" />
              </svg>
            </div>
            <div>
              <h2 className="text-xl font-extrabold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                Good morning, {state.currentUser?.name?.split(' ')[0] || 'Admin'}
              </h2>
              <p className="text-xs text-[#7B928C]">
                A calm overview of how students are doing today.
              </p>
            </div>
          </div>

          <div className="flex items-center gap-3">
            <button
              onClick={() => { void handleRefreshAll(); }}
              disabled={refreshing}
              className="inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-white border border-[#E2EBE5] text-xs font-bold text-[#315F56] hover:bg-[#EAF1E8] transition-colors shadow-xs disabled:opacity-60"
              title="Refresh live Supabase data"
            >
              <RefreshCw size={14} className={refreshing ? 'animate-spin' : ''} />
              <span>{refreshing ? 'Refreshing...' : 'Refresh'}</span>
            </button>
            <button
              onClick={() => setActiveTab('reported')}
              className="relative p-2.5 rounded-full bg-white border border-[#E2EBE5] text-[#315F56] hover:bg-[#EAF1E8] transition-colors shadow-xs"
              title="View reported posts"
            >
              <Bell size={18} />
              {openReportedCount > 0 && <span className="absolute top-1.5 right-1.5 w-2 h-2 rounded-full bg-[#E88E83]" />}
            </button>
          </div>
        </header>

        {state.syncErrors.length > 0 && (
          <div role="alert" className="mx-8 mt-4 rounded-2xl border border-[#E8D2C1] bg-[#FFF4EA] px-4 py-3 text-xs text-[#76543F]">
            {state.syncErrors.join(' ')}
          </div>
        )}
        {rpcError && (
          <div role="alert" className="mx-8 mt-4 rounded-2xl border border-[#E8D2C1] bg-[#FFF4EA] px-4 py-3 text-xs text-[#76543F] flex items-center justify-between gap-3">
            <span>{rpcError}</span>
            <button onClick={() => window.location.reload()} className="font-bold underline shrink-0">Reload</button>
          </div>
        )}
        {rpcLoading && !rpcError && (
          <p className="mx-8 mt-3 text-[11px] text-[#7B928C]">Loading privacy-safe institutional aggregates...</p>
        )}

        {/* Tab 1: Primary Dashboard View */}
        {activeTab === 'dashboard' && (
          <div className="p-4 sm:p-8 space-y-6 max-w-7xl">
            {/* Institutional Aggregate KPI Cards */}
            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-4">
              <div className="bg-[#EAF1E8] p-5 rounded-2xl border border-[#D5E3DB] shadow-xs flex flex-col justify-between">
                <div className="w-9 h-9 rounded-xl bg-white/70 text-[#4FA878] flex items-center justify-center mb-3">
                  <Users size={20} />
                </div>
                <div>
                  <span className="text-3xl font-extrabold text-[#2C3E3A] tracking-tight block" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    {totalStudents}
                  </span>
                  <span className="text-xs font-semibold text-[#6B7F7A] block">
                    Students ({activeAccountStudents} active)
                  </span>
                </div>
              </div>

              <div className="bg-[#EEE8F2] p-5 rounded-2xl border border-[#DFD7E6] shadow-xs flex flex-col justify-between">
                <div className="w-9 h-9 rounded-xl bg-white/70 text-[#9B7FA9] flex items-center justify-center mb-3">
                  <UserCheck size={20} />
                </div>
                <div>
                  <span className="text-3xl font-extrabold text-[#2C3E3A] tracking-tight block" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    {totalCounsellors}
                  </span>
                  <span className="text-xs font-semibold text-[#6B7F7A] block">
                    Counsellors ({activeCounsellors} active{pendingCounsellors > 0 ? `, ${pendingCounsellors} pending` : ''})
                  </span>
                </div>
              </div>

              <div className="bg-[#EAF1E8] p-5 rounded-2xl border border-[#D5E3DB] shadow-xs flex flex-col justify-between">
                <div className="w-9 h-9 rounded-xl bg-white/70 text-[#315F56] flex items-center justify-center mb-3">
                  <TrendingUp size={20} />
                </div>
                <div>
                  <span className="text-3xl font-extrabold text-[#2C3E3A] tracking-tight block" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    {activeLabel}
                  </span>
                  <span className="text-xs font-semibold text-[#6B7F7A] block">
                    Active students (7d)
                  </span>
                </div>
              </div>

              <div className="bg-[#F6E8DC] p-5 rounded-2xl border border-[#E9D5C4] shadow-xs flex flex-col justify-between">
                <div className="w-9 h-9 rounded-xl bg-white/70 text-[#E88E83] flex items-center justify-center mb-3">
                  <AlertTriangle size={20} />
                </div>
                <div>
                  <span className="text-3xl font-extrabold text-[#2C3E3A] tracking-tight block" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    {openReportedCount}
                  </span>
                  <span className="text-xs font-semibold text-[#6B7F7A] block">
                    Open reports ({state.reportedPosts.length} total)
                  </span>
                </div>
              </div>

              <div className="bg-[#DCE9F4] p-5 rounded-2xl border border-[#C6DCED] shadow-xs flex flex-col justify-between">
                <div className="w-9 h-9 rounded-xl bg-white/70 text-[#5580A0] flex items-center justify-center mb-3">
                  <Calendar size={20} />
                </div>
                <div>
                  <span className="text-3xl font-extrabold text-[#2C3E3A] tracking-tight block" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    {totalAppointmentsCount}
                  </span>
                  <span className="text-xs font-semibold text-[#6B7F7A] block">
                    Appointments ({pendingAppointmentsCount} pending • {confirmedAppointmentsCount} confirmed • {completedAppointmentsCount} done)
                  </span>
                </div>
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div className="bg-white px-5 py-3.5 rounded-2xl border border-[#E5EFE8] flex items-center justify-between text-xs">
                <span className="font-semibold text-[#6B7F7A]">Published Content Items</span>
                <span className="text-lg font-extrabold text-[#315F56]">{publishedContentCount}</span>
              </div>
              <div className="bg-white px-5 py-3.5 rounded-2xl border border-[#E5EFE8] flex items-center justify-between text-xs">
                <span className="font-semibold text-[#6B7F7A]">Upcoming Sessions</span>
                <span className="text-lg font-extrabold text-[#5580A0]">{upcomingAppointmentsCount}</span>
              </div>
              <div className="bg-white px-5 py-3.5 rounded-2xl border border-[#E5EFE8] flex items-center justify-between text-xs">
                <span className="font-semibold text-[#6B7F7A]">Pending Counsellor Approvals</span>
                <span className="text-lg font-extrabold text-[#9B7FA9]">{pendingCounsellors}</span>
              </div>
            </div>

            {/* Main Analytics Section: Line Chart & Donut Chart */}
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
              <div className="lg:col-span-7 bg-white p-6 rounded-3xl border border-[#E5EFE8] shadow-xs">
                <div className="flex items-center justify-between mb-4">
                  <div className="flex items-center gap-2">
                    <TrendingUp size={18} className="text-[#315F56]" />
                    <h3 className="text-sm font-bold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                      Active students, last 7 days
                    </h3>
                  </div>
                  <span className="text-xs text-[#8EA39C] font-semibold">
                    Mon - Sun
                  </span>
                </div>

                <WeeklyTrendChart
                  data={weeklyTrendData}
                  showAxes={true}
                  height={220}
                  color="#315F56"
                  fillColor="#A8C5AE"
                  emptyMessage="Analytics will update as student assessments are logged."
                />
              </div>

              <div className="lg:col-span-5 bg-white p-6 rounded-3xl border border-[#E5EFE8] shadow-xs flex flex-col justify-between">
                <div className="flex items-center justify-between mb-2">
                  <div className="flex items-center gap-2">
                    <span className="text-[#E88E83] text-sm">♥</span>
                    <h3 className="text-sm font-bold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                      Stress levels, anonymous totals
                    </h3>
                  </div>
                </div>

                <DonutChart counts={anonymousTotals} totalLabel="students" />
              </div>
            </div>

            {/* Privacy Notice Card */}
            <div className="p-4 bg-[#EAF1E8] rounded-2xl border border-[#D5E3DB] flex items-center justify-between shadow-xs">
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-full bg-[#4FA878] text-white flex items-center justify-center shrink-0">
                  <ShieldCheck size={18} />
                </div>
                <p className="text-xs text-[#315F56] leading-snug">
                  <strong>Privacy first.</strong> Admins can see counts only. Diaries, chats and individual stress results stay private to each student.
                </p>
              </div>
              <div className="opacity-60 hidden sm:block">
                <svg width="24" height="24" viewBox="0 0 24 24" fill="none">
                  <path d="M12 2C6.5 2 2 6.5 2 12C2 17.5 6.5 22 12 22C17.5 22 22 17.5 22 12" stroke="#A8C5AE" strokeWidth="2" strokeLinecap="round" />
                </svg>
              </div>
            </div>

            {/* Bottom Row */}
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
              <div className="lg:col-span-6 bg-white p-6 rounded-3xl border border-[#E5EFE8] shadow-xs flex flex-col justify-between">
                <div className="flex items-center justify-between mb-3">
                  <div className="flex items-center gap-2">
                    <Calendar size={18} className="text-[#315F56]" />
                    <h3 className="text-sm font-bold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                      Appointments
                    </h3>
                  </div>
                  <button
                    onClick={() => setActiveTab('appointments')}
                    className="text-xs font-bold text-[#315F56] hover:text-[#264A43] flex items-center gap-1 group"
                  >
                    <span>View all</span>
                    <ArrowRight size={14} className="transition-transform group-hover:translate-x-0.5" />
                  </button>
                </div>

                <div className="my-2">
                  <PastelHillsArt variant="mini" showSun={true} />
                </div>

                <p className="text-xs text-[#7B928C] mt-2">
                  {upcomingAppointmentsCount} pending or confirmed counselling consultations scheduled in the future.
                </p>
              </div>

              <div className="lg:col-span-6 bg-white p-6 rounded-3xl border border-[#E5EFE8] shadow-xs flex flex-col justify-between">
                <div className="flex items-center justify-between mb-2">
                  <div className="flex items-center gap-2">
                    <Activity size={18} className="text-[#315F56]" />
                    <h3 className="text-sm font-bold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                      Activity log
                    </h3>
                  </div>
                  <span className="text-xs font-bold text-[#315F56]">
                    {barTotalLabel}
                  </span>
                </div>

                <ActivityBarChart
                  data={barChartData}
                  countLabel={barTotalLabel}
                />

                <p className="text-xs text-[#7B928C] mt-2">
                  Aggregated student activity only. Daily values below three active students are hidden for privacy.
                </p>
              </div>
            </div>

            {/* Top 5 Wellness Interventions by Average Stress Improvement */}
            <div className="bg-white p-6 rounded-3xl border border-[#E5EFE8] shadow-xs">
              <div className="flex items-center justify-between mb-4">
                <div className="flex items-center gap-2">
                  <Sparkles size={18} className="text-[#315F56]" />
                  <h3 className="text-sm font-bold text-[#2C3E3A]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    Top 5 Interventions by Student Stress Reduction
                  </h3>
                </div>
                <button
                  onClick={() => setActiveTab('content')}
                  className="text-xs font-bold text-[#315F56] hover:text-[#264A43] flex items-center gap-1 group"
                >
                  <span>Manage all content</span>
                  <ArrowRight size={14} className="transition-transform group-hover:translate-x-0.5" />
                </button>
              </div>
              <div className="overflow-x-auto">
                <table className="w-full text-left text-xs">
                  <thead className="bg-[#FAF5EC] border-b border-[#E8E2D5] text-[#6B7F7A] font-bold">
                    <tr>
                      <th className="p-3">Title</th>
                      <th className="p-3">Type</th>
                      <th className="p-3">Target Stress</th>
                      <th className="p-3">Duration</th>
                      <th className="p-3 text-right">Avg Stress Drop</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#E5EFE8]">
                    {contentLoadState === 'loading' ? (
                      <tr><td colSpan={5} className="p-6 text-center text-xs text-[#7B928C]">Loading the wellness library...</td></tr>
                    ) : contentLoadState === 'error' ? (
                      <tr><td colSpan={5} className="p-6 text-center text-xs text-[#9A6A50]">Unable to load the wellness library. Open Content Library to retry.</td></tr>
                    ) : topContentItems.length === 0 ? (
                      <tr><td colSpan={5} className="p-6 text-center text-xs text-[#7B928C]">No published wellness content yet.</td></tr>
                    ) : topContentItems.map((item) => (
                      <tr key={item.id} className="hover:bg-[#F9FCFA]">
                        <td className="p-3 font-bold text-[#2C3E3A]">{item.title}</td>
                        <td className="p-3">
                          <span className="capitalize px-2 py-0.5 rounded-full text-[11px] font-semibold bg-[#EAF1E8] text-[#315F56]">
                            {item.type}
                          </span>
                        </td>
                        <td className="p-3">
                          <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${
                            item.targetStressLevel.includes('High')
                              ? 'bg-[#FAECE8] text-[#C95B50]'
                              : item.targetStressLevel.includes('Moderate')
                              ? 'bg-[#FAF0E2] text-[#B87A28]'
                              : 'bg-[#EAF1E8] text-[#4FA878]'
                          }`}>
                            {item.targetStressLevel.join(', ')}
                          </span>
                        </td>
                        <td className="p-3 text-[#7B928C]">{item.durationMinutes} min</td>
                        <td className="p-3 text-right font-extrabold text-[#315F56]">
                          {item.avgImprovement > 0 ? `-${item.avgImprovement.toFixed(1)} pts` : 'Not enough data'}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        )}

        {/* Tab 2: Module 6 Content Management CRUD (Module 10) */}
        {activeTab === 'content' && (
          <div className="p-8 max-w-7xl">
            <ContentManager />
          </div>
        )}

        {/* Tab 3: Accounts & Counsellor Management */}
        {activeTab === 'accounts' && (() => {
          const query = accountSearch.trim().toLowerCase();
          const filteredUsers = state.users.filter((u) => {
            if (accountRoleFilter !== 'all' && u.role !== accountRoleFilter) return false;
            const isEnabled = u.isActive !== false;
            if (accountStatusFilter === 'active' && !isEnabled) return false;
            if (accountStatusFilter === 'disabled' && isEnabled) return false;
            if (query) {
              const hay = `${u.name} ${u.email} ${u.department || ''} ${u.title || ''}`.toLowerCase();
              if (!hay.includes(query)) return false;
            }
            return true;
          });
          const totalPages = Math.max(1, Math.ceil(filteredUsers.length / PAGE_SIZE));
          const safePage = Math.min(accountPage, totalPages);
          const pagedUsers = filteredUsers.slice((safePage - 1) * PAGE_SIZE, safePage * PAGE_SIZE);

          return (
            <div className="p-8 max-w-6xl space-y-4">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                <div>
                  <h3 className="text-lg font-bold text-[#315F56]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
                    Student & Counsellor Accounts
                  </h3>
                  <p className="text-xs text-[#7B928C]">
                    Approve and activate counsellors, manage roles, or disable accounts. Newly assigned counsellors remain inactive until approved by an administrator.
                  </p>
                </div>
                <span className="text-xs font-bold bg-[#EAF1E8] text-[#315F56] px-3 py-1 rounded-full border border-[#D5E3DB] shrink-0">
                  Showing {filteredUsers.length} of {state.users.length}
                </span>
              </div>

              <div className="flex flex-col sm:flex-row gap-3">
                <div className="relative flex-1">
                  <Search size={15} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
                  <input
                    type="text"
                    placeholder="Search by name, email, department, or title..."
                    value={accountSearch}
                    onChange={(e) => { setAccountSearch(e.target.value); setAccountPage(1); }}
                    className="w-full pl-9 pr-4 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
                  />
                </div>
                <select
                  value={accountRoleFilter}
                  onChange={(e) => { setAccountRoleFilter(e.target.value as any); setAccountPage(1); }}
                  className="px-3 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A]"
                >
                  <option value="all">All Roles</option>
                  <option value="student">Students</option>
                  <option value="counsellor">Counsellors</option>
                  <option value="admin">Admins</option>
                </select>
                <select
                  value={accountStatusFilter}
                  onChange={(e) => { setAccountStatusFilter(e.target.value as any); setAccountPage(1); }}
                  className="px-3 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A]"
                >
                  <option value="all">All Statuses</option>
                  <option value="active">Active</option>
                  <option value="disabled">Pending / Disabled</option>
                </select>
              </div>

              <div className="bg-white rounded-3xl border border-[#E5EFE8] overflow-x-auto shadow-xs">
                <table className="w-full text-left text-xs">
                  <thead className="bg-[#FAF5EC] border-b border-[#E8E2D5] text-[#6B7F7A] font-bold">
                    <tr>
                      <th className="p-4">Name</th>
                      <th className="p-4">Role</th>
                      <th className="p-4">Email</th>
                      <th className="p-4">Department / Title</th>
                      <th className="p-4">Created</th>
                      <th className="p-4">Status</th>
                      <th className="p-4 text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#E5EFE8]">
                    {pagedUsers.length === 0 ? (
                      <tr><td colSpan={7} className="p-8 text-center text-xs text-[#7B928C]">No accounts match the current search or filter.</td></tr>
                    ) : pagedUsers.map((user) => {
                      const isEnabled = user.isActive !== false;
                      const isPendingCounsellor = user.role === 'counsellor' && !isEnabled;
                      return (
                        <tr key={user.id} className="hover:bg-[#F9FCFA] transition-colors">
                          <td className="p-4 font-bold text-[#2C3E3A]">{user.name}</td>
                          <td className="p-4">
                            {user.role === 'admin' ? (
                              <span className="px-2.5 py-1 rounded-xl text-xs font-bold bg-[#EEE8F2] text-[#704F7E]">Administrator</span>
                            ) : (
                              <select
                                value={user.role}
                                onChange={(e) => {
                                  const nextRole = e.target.value as any;
                                  if (confirm(`Change ${user.name}'s role to ${nextRole}?`)) {
                                    void updateUserRole(user.id, nextRole);
                                  }
                                }}
                                className="px-2.5 py-1 rounded-xl text-xs font-semibold border border-[#D5E3DB] bg-[#FAF5EC] text-[#2C3E3A] focus:outline-none focus:ring-1 focus:ring-[#315F56]"
                              >
                                <option value="student">Student</option>
                                <option value="counsellor">Counsellor</option>
                              </select>
                            )}
                          </td>
                          <td className="p-4 text-[#7B928C]">{user.email}</td>
                          <td className="p-4 text-[#4F6862]">{user.title || user.department || 'Not specified'}</td>
                          <td className="p-4 text-[#7B928C]">{user.createdAt || '—'}</td>
                          <td className="p-4">
                            <span className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold ${
                              isEnabled
                                ? 'bg-[#EAF1E8] text-[#4FA878] border border-[#CFDFD3]'
                                : isPendingCounsellor
                                ? 'bg-[#FAF0E2] text-[#B87A28] border border-[#F3DFCA]'
                                : 'bg-[#FAECE8] text-[#C95B50] border border-[#EFC6BF]'
                            }`}>
                              <span className={`w-1.5 h-1.5 rounded-full ${isEnabled ? 'bg-[#4FA878]' : isPendingCounsellor ? 'bg-[#B87A28]' : 'bg-[#C95B50]'}`} />
                              {isEnabled ? 'Active' : isPendingCounsellor ? 'Pending Approval' : 'Disabled'}
                            </span>
                          </td>
                          <td className="p-4 text-right">
                            <button
                              disabled={user.role === 'admin'}
                              onClick={() => {
                                const actionLabel = isEnabled ? 'disable' : isPendingCounsellor ? 'approve and activate' : 'activate';
                                if (confirm(`Are you sure you want to ${actionLabel} ${user.name}'s account?`)) {
                                  void toggleUserActive(user.id);
                                }
                              }}
                              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all shadow-2xs disabled:opacity-40 disabled:cursor-not-allowed ${
                                isEnabled
                                  ? 'bg-[#FAF5EC] text-[#C95B50] border border-[#E88E83]/30 hover:bg-[#FAECE8]'
                                  : 'bg-[#315F56] text-white hover:bg-[#264A43]'
                              }`}
                            >
                              {isEnabled ? 'Disable' : isPendingCounsellor ? 'Approve & Activate' : 'Activate'}
                            </button>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>

              {totalPages > 1 && (
                <div className="flex items-center justify-between text-xs text-[#6B7F7A]">
                  <span>Page {safePage} of {totalPages}</span>
                  <div className="flex gap-2">
                    <button disabled={safePage <= 1} onClick={() => setAccountPage(safePage - 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Previous</button>
                    <button disabled={safePage >= totalPages} onClick={() => setAccountPage(safePage + 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Next</button>
                  </div>
                </div>
              )}
            </div>
          );
        })()}

        {/* Tab 4: Reported Posts */}
        {activeTab === 'reported' && (() => {
          const filteredReports = state.reportedPosts.filter((p) => reportFilter === 'all' || p.status === reportFilter);
          return (
            <div className="p-8 max-w-6xl space-y-4">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                <div>
                  <h3 className="text-lg font-bold text-[#315F56]">Student Content Reports</h3>
                  <p className="text-xs text-[#7B928C]">
                    Moderate reported posts using only the submitted reason and reporter identity. Private diaries and chats are never exposed.
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <select
                    value={reportFilter}
                    onChange={(e) => setReportFilter(e.target.value as any)}
                    className="px-3 py-1.5 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A]"
                  >
                    <option value="all">All Reports ({state.reportedPosts.length})</option>
                    <option value="open">Pending Review ({openReportedCount})</option>
                    <option value="reviewed">Resolved</option>
                    <option value="dismissed">Dismissed</option>
                  </select>
                </div>
              </div>

              {filteredReports.length === 0 ? (
                <div className="bg-white p-8 rounded-3xl border border-[#E5EFE8] text-center space-y-2">
                  <ShieldCheck size={32} className="mx-auto text-[#4FA878]" />
                  <h4 className="text-sm font-bold text-[#2C3E3A]">No reports in this view</h4>
                  <p className="text-xs text-[#7B928C]">Submitted student reports will appear here for moderation.</p>
                </div>
              ) : (
                <div className="space-y-3">
                  {filteredReports.map((post) => {
                    const statusLabel = post.status === 'open' ? 'Pending Review' : post.status === 'reviewed' ? 'Resolved' : 'Dismissed';
                    return (
                      <div key={post.id} className="bg-white p-5 rounded-2xl border border-[#E5EFE8] shadow-xs flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div className="space-y-1.5 flex-1">
                          <div className="flex flex-wrap items-center gap-2">
                            <span className="text-xs font-bold text-[#2C3E3A]">Reported by {post.reportedBy}</span>
                            <span className="text-[11px] text-[#8EA39C]">• {post.date}</span>
                            <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${
                              post.status === 'open' ? 'bg-[#FAF0E2] text-[#B87A28]' : post.status === 'reviewed' ? 'bg-[#EAF1E8] text-[#315F56]' : 'bg-gray-100 text-gray-600'
                            }`}>
                              {statusLabel}
                            </span>
                          </div>
                          <p className="text-xs text-[#4F6862]">
                            <strong>Reason:</strong> {post.reason}
                          </p>
                          {post.status === 'open' && (
                            <input
                              type="text"
                              placeholder="Optional moderation decision note..."
                              value={reportNotes[post.id] || ''}
                              onChange={(e) => setReportNotes((prev) => ({ ...prev, [post.id]: e.target.value }))}
                              className="w-full max-w-md px-3 py-1.5 bg-[#FAF5EC] border border-[#D5E3DB] rounded-xl text-[11px]"
                            />
                          )}
                        </div>
                        {post.status === 'open' && (
                          <div className="flex items-center gap-2 shrink-0">
                            <button
                              onClick={() => {
                                if (confirm('Mark this report as resolved?')) {
                                  void setReportedPostStatus(post.id, 'reviewed', reportNotes[post.id]);
                                }
                              }}
                              className="px-3 py-1.5 bg-[#315F56] text-white text-xs font-bold rounded-xl hover:bg-[#264A43] transition-colors"
                            >
                              Resolve
                            </button>
                            <button
                              onClick={() => {
                                if (confirm('Dismiss this report as invalid?')) {
                                  void setReportedPostStatus(post.id, 'dismissed', reportNotes[post.id]);
                                }
                              }}
                              className="px-3 py-1.5 bg-[#FAF5EC] text-[#7B928C] text-xs font-semibold rounded-xl hover:bg-[#EAF1E8] transition-colors"
                            >
                              Dismiss
                            </button>
                          </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              )}
            </div>
          );
        })()}

        {/* Tab 5: Appointments Management */}
        {activeTab === 'appointments' && (() => {
          const slotCounts = new Map<string, number>();
          state.appointments.forEach((a) => {
            if ((a.status === 'pending' || a.status === 'confirmed') && a.scheduledAt) {
              const key = `${a.counsellorId}::${a.scheduledAt}`;
              slotCounts.set(key, (slotCounts.get(key) || 0) + 1);
            }
          });

          const q = aptSearch.trim().toLowerCase();
          const filteredApts = state.appointments.filter((a) => {
            if (aptStatusFilter !== 'all' && a.status !== aptStatusFilter) return false;
            if (q && !`${a.studentName} ${a.counsellorName}`.toLowerCase().includes(q)) return false;
            return true;
          });
          const totalPages = Math.max(1, Math.ceil(filteredApts.length / PAGE_SIZE));
          const safePage = Math.min(aptPage, totalPages);
          const pagedApts = filteredApts.slice((safePage - 1) * PAGE_SIZE, safePage * PAGE_SIZE);

          return (
            <div className="p-8 max-w-6xl space-y-4">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                <div>
                  <h3 className="text-lg font-bold text-[#315F56]">Institutional Counselling Schedule</h3>
                  <p className="text-xs text-[#7B928C]">
                    Monitor appointment statuses and resolve scheduling conflicts without exposing private counselling notes.
                  </p>
                </div>
                <div className="flex flex-wrap gap-2 text-[11px] font-bold">
                  <span className="px-2.5 py-1 rounded-full bg-[#FAF0E2] text-[#B87A28]">{pendingAppointmentsCount} Pending</span>
                  <span className="px-2.5 py-1 rounded-full bg-[#EAF1E8] text-[#315F56]">{confirmedAppointmentsCount} Confirmed</span>
                  <span className="px-2.5 py-1 rounded-full bg-[#DCE9F4] text-[#5580A0]">{completedAppointmentsCount} Completed</span>
                </div>
              </div>

              <div className="flex flex-col sm:flex-row gap-3">
                <div className="relative flex-1">
                  <Search size={15} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
                  <input
                    type="text"
                    placeholder="Search by student or counsellor name..."
                    value={aptSearch}
                    onChange={(e) => { setAptSearch(e.target.value); setAptPage(1); }}
                    className="w-full pl-9 pr-4 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
                  />
                </div>
                <select
                  value={aptStatusFilter}
                  onChange={(e) => { setAptStatusFilter(e.target.value as any); setAptPage(1); }}
                  className="px-3 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A]"
                >
                  <option value="all">All Statuses</option>
                  <option value="pending">Pending</option>
                  <option value="confirmed">Confirmed</option>
                  <option value="completed">Completed</option>
                  <option value="cancelled">Cancelled</option>
                </select>
              </div>

              <div className="bg-white rounded-3xl border border-[#E5EFE8] overflow-x-auto shadow-xs">
                <table className="w-full text-left text-xs">
                  <thead className="bg-[#FAF5EC] border-b border-[#E8E2D5] text-[#6B7F7A] font-bold">
                    <tr>
                      <th className="p-4">Student</th>
                      <th className="p-4">Counsellor</th>
                      <th className="p-4">Date & Time</th>
                      <th className="p-4">Format</th>
                      <th className="p-4">Status & Alerts</th>
                      <th className="p-4 text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#E5EFE8]">
                    {pagedApts.length === 0 ? (
                      <tr><td colSpan={6} className="p-8 text-center text-xs text-[#7B928C]">No counselling appointments match your filter.</td></tr>
                    ) : pagedApts.map((apt) => {
                      const isOverduePending = apt.status === 'pending' && Boolean(apt.scheduledAt) && Date.parse(apt.scheduledAt!) < Date.now();
                      const hasConflict = (apt.status === 'pending' || apt.status === 'confirmed') && Boolean(apt.scheduledAt) && (slotCounts.get(`${apt.counsellorId}::${apt.scheduledAt}`) || 0) > 1;
                      return (
                        <tr key={apt.id} className="hover:bg-[#F9FCFA]">
                          <td className="p-4 font-bold text-[#2C3E3A]">{apt.studentName}</td>
                          <td className="p-4 text-[#4F6862]">{apt.counsellorName}</td>
                          <td className="p-4 text-[#7B928C]">{apt.date}, {apt.time}</td>
                          <td className="p-4 capitalize text-[#7B928C]">{apt.sessionType}</td>
                          <td className="p-4">
                            <div className="flex flex-wrap items-center gap-1.5">
                              <span className={`px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${
                                apt.status === 'confirmed'
                                  ? 'bg-[#EAF1E8] text-[#315F56]'
                                  : apt.status === 'pending'
                                  ? 'bg-[#FAF0E2] text-[#B87A28]'
                                  : apt.status === 'completed'
                                  ? 'bg-[#DCE9F4] text-[#5580A0]'
                                  : 'bg-[#FAECE8] text-[#C95B50]'
                              }`}>
                                {apt.status}
                              </span>
                              {isOverduePending && (
                                <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#FAECE8] text-[#C95B50]">Overdue pending</span>
                              )}
                              {hasConflict && (
                                <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#F6E8DC] text-[#9B684B]">Slot conflict</span>
                              )}
                            </div>
                          </td>
                          <td className="p-4 text-right">
                            <div className="flex items-center justify-end gap-1.5">
                              {apt.status === 'pending' && (
                                <button
                                  onClick={() => { if (confirm('Confirm this appointment?')) void adminUpdateAppointmentStatus(apt.id, 'confirmed'); }}
                                  className="px-2.5 py-1 rounded-lg bg-[#EAF1E8] text-[#315F56] font-bold hover:bg-[#DCE8DF]"
                                >
                                  Confirm
                                </button>
                              )}
                              {apt.status === 'confirmed' && (
                                <button
                                  onClick={() => { if (confirm('Mark this appointment as completed?')) void adminUpdateAppointmentStatus(apt.id, 'completed'); }}
                                  className="px-2.5 py-1 rounded-lg bg-[#DCE9F4] text-[#5580A0] font-bold"
                                >
                                  Complete
                                </button>
                              )}
                              {(apt.status === 'pending' || apt.status === 'confirmed') && (
                                <button
                                  onClick={() => { if (confirm('Cancel this appointment?')) void adminUpdateAppointmentStatus(apt.id, 'cancelled'); }}
                                  className="px-2.5 py-1 rounded-lg bg-[#FAECE8] text-[#C95B50] font-bold"
                                >
                                  Cancel
                                </button>
                              )}
                            </div>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>

              {totalPages > 1 && (
                <div className="flex items-center justify-between text-xs text-[#6B7F7A]">
                  <span>Page {safePage} of {totalPages}</span>
                  <div className="flex gap-2">
                    <button disabled={safePage <= 1} onClick={() => setAptPage(safePage - 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Previous</button>
                    <button disabled={safePage >= totalPages} onClick={() => setAptPage(safePage + 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Next</button>
                  </div>
                </div>
              )}
            </div>
          );
        })()}

        {/* Tab 6: Activity Log */}
        {activeTab === 'activity' && (() => {
          const q = logSearch.trim().toLowerCase();
          const filteredLogs = state.activityLogs.filter((log) => {
            if (logCategoryFilter !== 'all' && log.category !== logCategoryFilter) return false;
            if (q && !log.message.toLowerCase().includes(q)) return false;
            return true;
          });
          const totalPages = Math.max(1, Math.ceil(filteredLogs.length / PAGE_SIZE));
          const safePage = Math.min(logPage, totalPages);
          const pagedLogs = filteredLogs.slice((safePage - 1) * PAGE_SIZE, safePage * PAGE_SIZE);

          return (
            <div className="p-8 max-w-6xl space-y-4">
              <div>
                <h3 className="text-lg font-bold text-[#315F56]">System Activity & Audit Log</h3>
                <p className="text-xs text-[#7B928C]">
                  Append-only administrative and system audit trail. Passwords, private diaries, and confidential notes are never stored here.
                </p>
              </div>

              <div className="flex flex-col sm:flex-row gap-3">
                <div className="relative flex-1">
                  <Search size={15} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
                  <input
                    type="text"
                    placeholder="Search audit log descriptions..."
                    value={logSearch}
                    onChange={(e) => { setLogSearch(e.target.value); setLogPage(1); }}
                    className="w-full pl-9 pr-4 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
                  />
                </div>
                <select
                  value={logCategoryFilter}
                  onChange={(e) => { setLogCategoryFilter(e.target.value as any); setLogPage(1); }}
                  className="px-3 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A]"
                >
                  <option value="all">All Categories</option>
                  <option value="auth">Auth</option>
                  <option value="appointment">Appointment</option>
                  <option value="assessment">Assessment</option>
                  <option value="system">System</option>
                </select>
              </div>

              <div className="bg-white rounded-3xl border border-[#E5EFE8] p-4 shadow-xs divide-y divide-[#F0F5F2]">
                {pagedLogs.length === 0 ? (
                  <p className="py-8 text-center text-xs text-[#7B928C]">No audit records match your filter.</p>
                ) : pagedLogs.map((log) => (
                  <div key={log.id} className="py-3 px-2 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs">
                    <div className="flex items-center gap-3">
                      <span className={`w-2 h-2 rounded-full shrink-0 ${
                        log.category === 'auth'
                          ? 'bg-[#5580A0]'
                          : log.category === 'assessment'
                          ? 'bg-[#4FA878]'
                          : log.category === 'appointment'
                          ? 'bg-[#9B7FA9]'
                          : 'bg-[#EAB368]'
                      }`} />
                      <span className="font-medium text-[#2C3E3A]">{log.message}</span>
                    </div>
                    <div className="flex items-center gap-2 shrink-0">
                      {log.userId && (
                        <span className="px-2 py-0.5 rounded-md text-[10px] font-mono bg-[#F4F7F5] text-[#6B7F7A]">
                          actor:{log.userId.slice(0, 8)}
                        </span>
                      )}
                      <span className="px-2 py-0.5 rounded-md text-[10px] font-semibold uppercase bg-[#FAF5EC] text-[#7B928C]">
                        {log.category}
                      </span>
                      <span className="text-[11px] text-[#8EA39C]">{log.timestamp}</span>
                    </div>
                  </div>
                ))}
              </div>

              {totalPages > 1 && (
                <div className="flex items-center justify-between text-xs text-[#6B7F7A]">
                  <span>Page {safePage} of {totalPages}</span>
                  <div className="flex gap-2">
                    <button disabled={safePage <= 1} onClick={() => setLogPage(safePage - 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Previous</button>
                    <button disabled={safePage >= totalPages} onClick={() => setLogPage(safePage + 1)} className="px-3 py-1 rounded-xl bg-white border border-[#D5E3DB] disabled:opacity-40">Next</button>
                  </div>
                </div>
              )}
            </div>
          );
        })()}
      </main>
    </div>
  );
};
