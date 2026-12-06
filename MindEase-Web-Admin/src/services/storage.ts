import {
  UserProfile,
  StressAssessment,
  DailyHabit,
  Appointment,
  ReportedPost,
  ActivityLogItem,
  StressCategory,
  UserRole
} from '../types';

import {
  fetchLiveProfiles,
  fetchLiveAppointments,
  insertLiveAppointment,
  insertLiveAssessment,
  insertLiveHabit,
  updateLiveProfile,
  updateLiveAppointmentStatus,
  sendNotification,
  fetchReportedPosts,
  fetchActivityLogs,
  insertActivityLog,
  supabase
} from './realDb';
import { uuid } from './platform';

/** Returns YYYY-MM-DD in the user's local timezone (fixes UTC date drift). */
export function localDateStr(date = new Date()): string {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export interface AppState {
  currentUser: UserProfile | null;
  users: UserProfile[];
  assessments: StressAssessment[];
  habits: DailyHabit[];
  appointments: Appointment[];
  reportedPosts: ReportedPost[];
  activityLogs: ActivityLogItem[];
  weeklyActivity: number[];
  anonymousStressCounts: {
    low: number;
    moderate: number;
    high: number;
  };
  syncErrors: string[];
}

const STORAGE_KEY = 'mindease_production_state_v3';

export const getInitialProductionState = (): AppState => {
  return {
    currentUser: null,
    users: [],
    assessments: [],
    habits: [],
    appointments: [],
    reportedPosts: [],
    activityLogs: [],
    weeklyActivity: [0, 0, 0, 0, 0, 0, 0],
    anonymousStressCounts: {
      low: 0,
      moderate: 0,
      high: 0
    },
    syncErrors: []
  };
};

export const loadAppState = (): AppState => {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw);
      return { ...getInitialProductionState(), ...parsed, syncErrors: Array.isArray(parsed.syncErrors) ? parsed.syncErrors : [] };
    }
  } catch (e) {
    console.error('Error loading production state:', e);
  }
  const initial = getInitialProductionState();
  persistAppState(initial);
  return initial;
};

export const persistAppState = (state: AppState) => {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch (e) {
    console.error('Error saving state:', e);
  }
};

type Listener = () => void;
const listeners = new Set<Listener>();

export const subscribeToState = (listener: Listener) => {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
};

export const notifyStateChange = () => {
  listeners.forEach((l) => l());
};

// Clear user-linked cache whenever there is no verified administrator session.
const clearUserScopedState = (state: AppState) => {
  state.currentUser = null;
  state.users = [];
  state.assessments = [];
  state.habits = [];
  state.appointments = [];
  state.reportedPosts = [];
  state.activityLogs = [];
  state.weeklyActivity = [0, 0, 0, 0, 0, 0, 0];
  state.anonymousStressCounts = { low: 0, moderate: 0, high: 0 };
  state.syncErrors = [];
};

// Background live sync from Supabase. Cached identity is never treated as a session.
export const syncWithSupabase = async (): Promise<UserRole | null> => {
  const state = loadAppState();
  try {
    const { data: sessionData, error: sessionError } = await supabase.auth.getSession();
    const session = sessionData.session;
    if (sessionError || !session) {
      clearUserScopedState(state);
      persistAppState(state);
      notifyStateChange();
      return null;
    }

    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('id, email, full_name, role, department, title, share_data_with_counsellor, is_active')
      .eq('id', session.user.id)
      .maybeSingle();

    if (profileError || !profile || profile.is_active !== true || profile.role !== 'admin') {
      await supabase.auth.signOut();
      clearUserScopedState(state);
      persistAppState(state);
      notifyStateChange();
      return null;
    }

    state.currentUser = {
      id: profile.id,
      name: profile.full_name || 'Administrator',
      email: profile.email || session.user.email || '',
      role: 'admin',
      department: profile.department || undefined,
      title: profile.title || undefined,
      shareDataWithCounsellor: Boolean(profile.share_data_with_counsellor),
      isActive: true
    };

    const results = await Promise.allSettled([
      fetchLiveProfiles(),
      fetchLiveAppointments(),
      fetchReportedPosts(),
      fetchActivityLogs()
    ]);

    const labels = ['Account directory', 'Appointments', 'Student reports', 'Activity log'];
    state.syncErrors = [];
    results.forEach((result, index) => {
      if (result.status === 'rejected') state.syncErrors.push(`${labels[index]} could not be loaded. Please retry.`);
    });

    // Empty results replace stale caches; a failed query is shown as an error, not old data.
    state.users = results[0].status === 'fulfilled' ? results[0].value : [];
    state.appointments = results[1].status === 'fulfilled' ? results[1].value : [];
    state.reportedPosts = results[2].status === 'fulfilled' ? results[2].value : [];
    state.activityLogs = results[3].status === 'fulfilled' ? results[3].value : [];
    // Individual student stress results and habit logs are intentionally not loaded
    // into the administrator client. Analytics come only from aggregate RPCs.
    state.assessments = [];
    state.habits = [];
    persistAppState(state);
    notifyStateChange();
    return 'admin';
  } catch (err) {
    console.error('Supabase sync error:', err);
    // Do not show potentially stale cached personal data after an unverified startup.
    clearUserScopedState(state);
    persistAppState(state);
    notifyStateChange();
    return null;
  }
};

export const setUserSession = (user: UserProfile) => {
  const state = loadAppState();
  const existingIdx = state.users.findIndex(
    (u) => u.id === user.id || u.email.toLowerCase() === user.email.toLowerCase()
  );
  if (existingIdx >= 0) {
    state.users[existingIdx] = { ...state.users[existingIdx], ...user };
  } else {
    state.users.push(user);
  }
  state.currentUser = user;
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    userId: user.id,
    timestamp: new Date().toLocaleString(),
    message: `An administrator (${user.name}) signed in`,
    category: 'auth'
  });
  persistAppState(state);
  notifyStateChange();
  void insertActivityLog(`Administrator ${user.name} signed in`, 'auth');
};

export const addStressAssessment = (studentId: string, score: number, category: StressCategory, factors: string[] = []) => {
  const state = loadAppState();
  const newAssessment: StressAssessment = {
    id: `asm-${Date.now()}`,
    studentId,
    score,
    category,
    date: new Date().toISOString(),
    factors
  };

  // Keep full history rather than overwriting
  state.assessments = [newAssessment, ...state.assessments];

  if (category === 'Low') state.anonymousStressCounts.low += 1;
  else if (category === 'Moderate') state.anonymousStressCounts.moderate += 1;
  else state.anonymousStressCounts.high += 1;

  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    timestamp: 'Just now',
    message: 'A student completed a stress check-in',
    category: 'assessment'
  });

  persistAppState(state);
  notifyStateChange();

  // Push to Supabase
  insertLiveAssessment({ studentId, score, category, factors }).catch((err) =>
    console.warn('Supabase assessment async insert:', err)
  );
};

export const updateHabits = (
  studentId: string,
  habits: { sleepHours: number | null; screenTimeHours: number | null; stepCount: number | null; waterGlasses?: number; moodRating?: number }
) => {
  const state = loadAppState();
  const today = localDateStr();
  // Match on both studentId AND date for multi-day history
  const existingIndex = state.habits.findIndex(
    (h) => h.studentId === studentId && h.date === today
  );
  const updatedHabit: DailyHabit = {
    id: `habit-${Date.now()}`,
    studentId,
    date: today,
    sleepHours: habits.sleepHours,
    screenTimeHours: habits.screenTimeHours,
    stepCount: habits.stepCount,
    waterGlasses: habits.waterGlasses,
    moodRating: habits.moodRating
  };

  if (existingIndex >= 0) {
    state.habits[existingIndex] = updatedHabit;
  } else {
    state.habits.unshift(updatedHabit);
  }

  const student = state.users.find((u) => u.id === studentId);
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    timestamp: 'Just now',
    message: `${student?.name || 'Student'} logged daily lifestyle metrics`,
    category: 'system'
  });

  persistAppState(state);
  notifyStateChange();

  insertLiveHabit({
    studentId,
    date: today,
    sleepHours: habits.sleepHours,
    screenTimeHours: habits.screenTimeHours,
    stepCount: habits.stepCount
  }).catch((err) => console.warn('Habit sync failed', err));
};

export const getWeeklyActivityTrend = (state: AppState): number[] => {
  const days: number[] = [0, 0, 0, 0, 0, 0, 0];
  const now = new Date();
  for (let i = 6; i >= 0; i--) {
    const d = new Date(now);
    d.setDate(d.getDate() - i);
    const dateStr = localDateStr(d);

    const asms = state.assessments.filter((a) => a.date?.startsWith(dateStr)).length;
    const habs = state.habits.filter((h) => h.date === dateStr).length;
    days[6 - i] = asms + habs;
  }
  return days;
};

export const getActiveStudentsLast7Days = (state: AppState): number => {
  const sevenDaysAgo = new Date();
  sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);
  const cutoff = sevenDaysAgo.toISOString();

  const activeStudentIds = new Set<string>();
  state.assessments.forEach((a) => {
    if (a.date >= cutoff) activeStudentIds.add(a.studentId);
  });
  state.habits.forEach((h) => {
    if (h.date >= cutoff.split('T')[0]) activeStudentIds.add(h.studentId);
  });

  return activeStudentIds.size;
};

export const updateAppointmentStatus = (appointmentId: string, status: 'confirmed' | 'cancelled') => {
  const state = loadAppState();
  const apt = state.appointments.find((a) => a.id === appointmentId);
  if (apt) {
    apt.status = status;
    state.activityLogs.unshift({
      id: `act-${Date.now()}`,
      timestamp: 'Just now',
      message: `Consultation for ${apt.studentName} was ${status === 'confirmed' ? 'confirmed' : 'declined'} by counsellor`,
      category: 'appointment'
    });
    persistAppState(state);
    notifyStateChange();

    updateLiveAppointmentStatus(appointmentId, status).catch((err) =>
      console.warn('Supabase appointment status update notice:', err)
    );

    sendNotification(
      apt.studentId,
      status === 'confirmed' ? 'Session Confirmed' : 'Session Declined',
      `Your consultation with ${apt.counsellorName} for ${apt.date} has been ${status}.`
    ).catch((err) => console.warn('Notification sync notice:', err));
  }
};

export const bookNewAppointment = (appointment: Omit<Appointment, 'id' | 'status'>) => {
  const state = loadAppState();
  const newApt: Appointment = {
    ...appointment,
    id: uuid(),
    status: 'pending'
  };

  state.appointments.unshift(newApt);
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    timestamp: 'Just now',
    message: `New consultation requested by ${appointment.studentName}`,
    category: 'appointment'
  });

  persistAppState(state);
  notifyStateChange();

  // Push to Supabase with real UUID
  insertLiveAppointment(newApt).catch((err) =>
    console.warn('Supabase appointment async insert:', err)
  );

  sendNotification(
    appointment.counsellorId,
    'New Session Request',
    `Consultation requested by ${appointment.studentName} for ${appointment.date} at ${appointment.time}.`
  ).catch((err) => console.warn('Notification sync notice:', err));
};

export const toggleStudentPermission = async (studentId: string): Promise<boolean> => {
  const state = loadAppState();
  const user = state.currentUser;
  if (!user || user.role !== 'student' || user.id !== studentId) return false;
  const nextValue = !user.shareDataWithCounsellor;
  const saved = await updateLiveProfile(studentId, { share_data_with_counsellor: nextValue });
  if (!saved) return false;
  user.shareDataWithCounsellor = nextValue;
  const profile = state.users.find((u) => u.id === studentId);
  if (profile) profile.shareDataWithCounsellor = nextValue;
  persistAppState(state);
  notifyStateChange();
  return true;
};

export const adminUpdateAppointmentStatus = async (
  appointmentId: string,
  status: 'confirmed' | 'completed' | 'cancelled'
): Promise<boolean> => {
  const state = loadAppState();
  if (!state.currentUser || state.currentUser.role !== 'admin') return false;
  const apt = state.appointments.find((a) => a.id === appointmentId);
  if (!apt) return false;

  const saved = await updateLiveAppointmentStatus(appointmentId, status);
  if (!saved) return false;

  apt.status = status;
  const message = `Admin updated appointment ${appointmentId.slice(0, 8)} (${apt.studentName} with ${apt.counsellorName}) to ${status}`;
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    userId: state.currentUser.id,
    timestamp: new Date().toLocaleString(),
    message,
    category: 'appointment'
  });
  persistAppState(state);
  notifyStateChange();
  await insertActivityLog(message, 'appointment');
  return true;
};

export const setReportedPostStatus = async (
  id: string,
  status: 'reviewed' | 'dismissed',
  decisionNote?: string
): Promise<boolean> => {
  const state = loadAppState();
  if (!state.currentUser || state.currentUser.role !== 'admin') return false;
  const report = state.reportedPosts.find((r) => r.id === id);
  if (!report) return false;

  const databaseStatus = status === 'reviewed' ? 'hidden' : 'dismissed';
  const { error } = await supabase
    .from('post_reports')
    .update({ status: databaseStatus })
    .eq('id', id);
  if (error) {
    console.warn('Report status update failed:', error.message);
    return false;
  }

  report.status = status;
  const noteSuffix = decisionNote?.trim() ? ` (${decisionNote.trim()})` : '';
  const message = `Admin marked report ${id.slice(0, 8)} as ${status === 'reviewed' ? 'resolved' : 'dismissed'}${noteSuffix}`;
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    userId: state.currentUser.id,
    timestamp: new Date().toLocaleString(),
    message,
    category: 'system'
  });
  persistAppState(state);
  notifyStateChange();
  await insertActivityLog(message, 'system');
  return true;
};

export const updateUserRole = async (userId: string, newRole: UserRole): Promise<boolean> => {
  const state = loadAppState();
  const user = state.users.find((u) => u.id === userId);
  if (!user || !state.currentUser || state.currentUser.role !== 'admin') return false;
  if (user.role === 'admin' || newRole === 'admin' || userId === state.currentUser.id) return false;

  const dbRole = newRole === 'counsellor' ? 'counselor' : newRole;
  // Newly assigned counsellors must be explicitly activated by the admin.
  const fields = newRole === 'counsellor'
    ? { role: dbRole, is_active: false }
    : { role: dbRole };
  const saved = await updateLiveProfile(userId, fields);
  if (!saved) return false;

  user.role = newRole;
  if (newRole === 'counsellor') user.isActive = false;
  const msg = `Role for ${user.name} changed to ${newRole}`;
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    timestamp: new Date().toLocaleString(),
    message: msg,
    category: 'auth'
  });
  await insertActivityLog(msg, 'auth');
  persistAppState(state);
  notifyStateChange();
  return true;
};

export const toggleUserActive = async (userId: string): Promise<boolean> => {
  const state = loadAppState();
  const user = state.users.find((u) => u.id === userId);
  if (!user || !state.currentUser || state.currentUser.role !== 'admin') return false;
  if (userId === state.currentUser.id || user.role === 'admin') return false;

  const nextActive = user.isActive === false;
  const saved = await updateLiveProfile(userId, { is_active: nextActive });
  if (!saved) return false;

  user.isActive = nextActive;
  const msg = `Account for ${user.name} (${user.role}) was ${nextActive ? 'enabled' : 'disabled'} by admin`;
  state.activityLogs.unshift({
    id: `act-${Date.now()}`,
    timestamp: new Date().toLocaleString(),
    message: msg,
    category: 'auth'
  });
  await insertActivityLog(msg, 'auth');
  persistAppState(state);
  notifyStateChange();
  return true;
};

export const logoutUser = async () => {
  await supabase.auth.signOut();
  const state = loadAppState();
  clearUserScopedState(state);
  persistAppState(state);
  notifyStateChange();
};
