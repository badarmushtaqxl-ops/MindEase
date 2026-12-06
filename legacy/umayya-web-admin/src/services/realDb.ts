import { createClient, SupabaseClient } from '@supabase/supabase-js';
import { UserProfile, Appointment, StressAssessment, DailyHabit } from '../types';

const rawUrl = import.meta.env.VITE_SUPABASE_URL as string;
const supabaseKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string;
const cleanUrl = (rawUrl || '').replace(/\/rest\/v1\/?$/, '');

export const isSupabaseConfigured = Boolean(cleanUrl && supabaseKey && !cleanUrl.includes('placeholder'))

if (!isSupabaseConfigured) {
  console.warn('MindEase: VITE_SUPABASE_URL / VITE_SUPABASE_ANON_KEY are missing. Create a .env file and rebuild.');
}

// Placeholders keep the app from crashing on start when .env is missing; requests simply fail.
export const supabase: SupabaseClient = createClient(
  cleanUrl || 'https://placeholder.supabase.co',
  supabaseKey || 'placeholder-anon-key'
);

/**
 * 1. PROFILES (Students, Counsellors, Admins)
 */
export async function fetchLiveProfiles(): Promise<UserProfile[]> {
  try {
    const { data, error } = await supabase
      .from('profiles')
      .select('id, email, full_name, role, department, title, share_data_with_counsellor, is_active, created_at')
      .order('created_at', { ascending: false });
    if (error) throw error;
    if (!data) return [];
    return data.map((row) => ({
      id: row.id,
      name: row.full_name || 'User',
      email: row.email || '',
      role: (row.role === 'counselor' ? 'counsellor' : row.role) as any,
      department: row.department,
      title: row.title,
      shareDataWithCounsellor: Boolean(row.share_data_with_counsellor),
      isActive: row.is_active === true,
      createdAt: row.created_at ? new Date(row.created_at).toLocaleDateString() : undefined
    }));
  } catch (err) {
    console.error('Failed to fetch profiles from Supabase:', err);
    throw err;
  }
}


export async function signInWithSupabase(email: string, password: string): Promise<{
  user: UserProfile | null;
  error: string | null;
}> {
  try {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) return { user: null, error: error.message };

    const userId = data.user?.id;
    if (!userId) {
      await supabase.auth.signOut();
      return { user: null, error: 'User ID missing from authentication session.' };
    }

    // The database profile is the sole source of role and activation status.
    // Never infer a role from user-editable auth metadata or create a fallback profile.
    const { data: profileRow, error: profileError } = await supabase
      .from('profiles')
      .select('id, email, full_name, role, department, title, share_data_with_counsellor, is_active')
      .eq('id', userId)
      .maybeSingle();

    if (profileError || !profileRow) {
      await supabase.auth.signOut();
      return {
        user: null,
        error: profileError
          ? 'We could not verify your account profile. Please contact the system administrator.'
          : 'No MindEase profile is linked to this account. Please contact the system administrator.'
      };
    }

    if (profileRow.is_active !== true) {
      await supabase.auth.signOut();
      return { user: null, error: 'This account is inactive. Please contact the system administrator.' };
    }

    const role = profileRow.role === 'counselor' ? 'counsellor' : profileRow.role;
    if (!['admin', 'student', 'counsellor'].includes(String(role))) {
      await supabase.auth.signOut();
      return { user: null, error: 'This account has an invalid role. Please contact the system administrator.' };
    }

    // This React application is the Admin Portal. Student and counsellor users
    // must use their Flutter apps instead.
    if (role !== 'admin') {
      await supabase.auth.signOut();
      return { user: null, error: 'This is not an administrator account. Students and counsellors must use the MindEase mobile app.' };
    }

    return {
      user: {
        id: profileRow.id,
        name: profileRow.full_name || 'Administrator',
        email: profileRow.email || email,
        role: 'admin',
        department: profileRow.department || undefined,
        title: profileRow.title || undefined,
        shareDataWithCounsellor: Boolean(profileRow.share_data_with_counsellor),
        isActive: true
      },
      error: null
    };
  } catch (err: any) {
    await supabase.auth.signOut().catch(() => undefined);
    return { user: null, error: err.message || 'Login failed. Please try again.' };
  }
}


export async function updateLiveProfile(id: string, fields: Record<string, unknown>) {
  const { error } = await supabase.from('profiles').update(fields).eq('id', id);
  if (error) console.warn('Profile update notice:', error.message);
  return !error;
}


export async function fetchLiveAppointments(): Promise<Appointment[]> {
  try {
    const { data, error } = await supabase
      .from('appointments')
      .select('id, student_id, counselor_id, scheduled_at, mode, fee_pkr, status, created_at, student:profiles!appointments_student_id_fkey(full_name), counsellor:profiles!appointments_counselor_id_fkey(full_name)')
      .order('created_at', { ascending: false });
    if (error) throw error;
    if (!data) return [];
    return data.map((row: any) => {
      const scheduled = row.scheduled_at ? new Date(row.scheduled_at) : null;
      return {
        id: row.id,
        studentId: row.student_id,
        studentName: row.student?.full_name || 'Student',
        counsellorId: row.counselor_id,
        counsellorName: row.counsellor?.full_name || 'Counsellor',
        date: scheduled ? scheduled.toLocaleDateString() : '',
        time: scheduled ? scheduled.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : '',
        scheduledAt: row.scheduled_at || undefined,
        sessionType: row.mode || 'video',
        fee: Number(row.fee_pkr || 0) > 0 ? `PKR ${row.fee_pkr}` : 'Free',
        status: row.status || 'pending',
      };
    });
  } catch (err) {
    console.error('Failed to fetch appointments from Supabase:', err);
    throw err;
  }
}

export async function insertLiveAppointment(appointment: Omit<Appointment, 'status'>): Promise<boolean> {
  try {
    const scheduledAt = appointment.scheduledAt || new Date(`${appointment.date} ${appointment.time}`).toISOString();
    const feePkr = Number((appointment.fee || 'Free').replace(/[^0-9]/g, '')) || 0;
    const { error } = await supabase.from('appointments').insert([{
      id: appointment.id,
      student_id: appointment.studentId,
      counselor_id: appointment.counsellorId,
      scheduled_at: scheduledAt,
      mode: appointment.sessionType,
      fee_pkr: feePkr,
      notes: appointment.notes || null,
      status: 'pending'
    }]);
    if (error) console.warn('Supabase appointment insert:', error.message);
    return !error;
  } catch (err) {
    console.error('Failed to insert appointment into Supabase:', err);
    return false;
  }
}

export async function updateLiveAppointmentStatus(appointmentId: string, status: string): Promise<boolean> {
  try {
    const { error } = await supabase.from('appointments').update({ status }).eq('id', appointmentId);
    if (error) console.warn('Appointment status update notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export async function fetchLiveAssessments(): Promise<StressAssessment[]> {
  try {
    const { data, error } = await supabase.from('stress_results').select('*').order('created_at', { ascending: false });
    if (error) throw error;
    return (data || []).map((row) => ({
      id: row.id,
      studentId: row.user_id,
      score: Number(row.final_score || 0),
      category: row.level,
      date: row.created_at,
      factors: row.factors || []
    }));
  } catch (err) {
    console.error('Failed to fetch stress results:', err);
    return [];
  }
}

export async function insertLiveAssessment(assessment: Omit<StressAssessment, 'id' | 'date'>): Promise<boolean> {
  try {
    const { error } = await supabase.from('stress_results').insert([{
      user_id: assessment.studentId,
      final_score: assessment.score,
      level: assessment.category,
      result_date: new Date().toISOString().slice(0, 10),
      kind: 'combined',
      factors: assessment.factors || []
    }]);
    if (error) console.warn('Stress result insert notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export async function fetchLiveHabits(): Promise<DailyHabit[]> {
  try {
    const { data, error } = await supabase.from('habit_logs').select('*').order('log_date', { ascending: false });
    if (error) throw error;
    return (data || []).map((row) => ({
      id: row.id,
      studentId: row.user_id,
      date: row.log_date,
      sleepHours: row.sleep_hours == null ? null : Number(row.sleep_hours),
      screenTimeHours: row.screen_hours == null ? null : Number(row.screen_hours),
      stepCount: row.steps == null ? null : Number(row.steps)
    }));
  } catch (err) {
    console.error('Failed to fetch habit logs:', err);
    return [];
  }
}

export async function insertLiveHabit(habit: {
  studentId: string;
  date: string;
  sleepHours: number | null;
  screenTimeHours: number | null;
  stepCount: number | null;
}): Promise<boolean> {
  try {
    const { error } = await supabase.from('habit_logs').upsert([{
      user_id: habit.studentId,
      log_date: habit.date,
      sleep_hours: habit.sleepHours,
      screen_hours: habit.screenTimeHours,
      steps: habit.stepCount
    }], { onConflict: 'user_id,log_date' });
    if (error) console.warn('Habit log upsert notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export async function insertLiveRating(rating: {
  userId: string;
  contentId: string;
  beforeRating: number;
  afterRating: number;
  dropScore?: number;
}): Promise<boolean> {
  try {
    const { error } = await supabase.from('activity_ratings').insert([{
      user_id: rating.userId,
      content_id: rating.contentId,
      stress_before: rating.beforeRating,
      stress_after: rating.afterRating
    }]);
    if (error) console.warn('Activity rating insert notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export async function fetchLiveContentItems(): Promise<any[]> {
  // Admins can read both published and unpublished rows via the "library read" RLS policy.
  const { data, error } = await supabase.from('content_items').select('*').order('title', { ascending: true });
  if (error) throw error;
  return (data || []).map((row) => ({
    id: row.id,
    title: row.title,
    type: row.type,
    language: row.language,
    durationMinutes: Number(row.duration_min || 5),
    url: row.url,
    thumbnail: row.thumbnail || '',
    tags: row.tags || [],
    targetStressLevel: row.target_stress_level || [],
    description: row.description || '',
    isActive: row.is_active === true
  }));
}

export async function uploadContentThumbnail(file: File): Promise<{ url: string | null; error?: string }> {
  try {
    const ext = (file.name.split('.').pop() || 'png').toLowerCase().replace(/[^a-z0-9]/g, '');
    const path = `thumbnails/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.${ext || 'png'}`;
    const { error: uploadError } = await supabase.storage
      .from('content-thumbnails')
      .upload(path, file, { upsert: true, contentType: file.type || 'image/png' });
    if (uploadError) {
      return { url: null, error: uploadError.message };
    }
    const { data } = supabase.storage.from('content-thumbnails').getPublicUrl(path);
    return { url: data?.publicUrl || null };
  } catch (err: any) {
    return { url: null, error: err?.message || 'Upload failed' };
  }
}

export async function syncLiveContentItem(item: any, isDelete = false): Promise<boolean> {
  try {
    if (isDelete) {
      const { error } = await supabase.from('content_items').update({ is_active: false }).eq('id', item.id);
      return !error;
    }
    const payload = {
      id: item.id,
      title: item.title,
      type: item.type,
      language: item.language,
      duration_min: item.durationMinutes,
      url: item.url,
      thumbnail: item.thumbnail || null,
      tags: item.tags || [],
      target_stress_level: item.targetStressLevel || [],
      description: item.description || '',
      is_active: item.isActive !== false
    };
    const { error } = await supabase.from('content_items').upsert([payload]);
    return !error;
  } catch {
    return false;
  }
}

export async function syncAllContentItems(items: any[]): Promise<boolean> {
  if (items.length === 0) return true;
  try {
    const rows = items.map((item) => ({
      id: item.id,
      title: item.title,
      type: item.type,
      language: item.language,
      duration_min: item.durationMinutes,
      url: item.url,
      thumbnail: item.thumbnail || null,
      tags: item.tags || [],
      target_stress_level: item.targetStressLevel || [],
      description: item.description || '',
      is_active: item.isActive !== false
    }));
    const { error } = await supabase.from('content_items').upsert(rows);
    if (error) console.warn('Content sync notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export interface AppNotification {
  id: string;
  user_id: string;
  title: string;
  body?: string;
  is_read: boolean;
  created_at: string;
}

export async function sendNotification(userId: string, title: string, body?: string): Promise<boolean> {
  try {
    const { error } = await supabase.from('notifications').insert([{
      user_id: userId,
      title,
      body,
      is_read: false
    }]);
    if (error) console.warn('Send notification notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

export async function fetchNotifications(userId: string): Promise<AppNotification[]> {
  try {
    const { data, error } = await supabase
      .from('notifications')
      .select('*')
      .eq('user_id', userId)
      .order('created_at', { ascending: false });
    if (error) {
      return [];
    }
    return data || [];
  } catch {
    return [];
  }
}

export async function markAllRead(userId: string): Promise<boolean> {
  try {
    const { error } = await supabase
      .from('notifications')
      .update({ is_read: true })
      .eq('user_id', userId);
    return !error;
  } catch {
    return false;
  }
}

/**
 * 6. MODULE 6 FAVOURITES & COMMUNITY AVERAGES (SUPABASE)
 */
export async function fetchContentFavourites(userId: string): Promise<string[]> {
  try {
    const { data, error } = await supabase
      .from('favorites')
      .select('content_id')
      .eq('user_id', userId);
    if (error || !data) return [];
    return data.map((r: any) => String(r.content_id));
  } catch {
    return [];
  }
}

export async function toggleLiveFavourite(userId: string, contentId: string, currentlyFav: boolean): Promise<boolean> {
  try {
    if (currentlyFav) {
      const { error } = await supabase
        .from('favorites')
        .delete()
        .eq('user_id', userId)
        .eq('content_id', contentId);
      return !error;
    } else {
      const { error } = await supabase
        .from('favorites')
        .insert([{ user_id: userId, content_id: contentId }]);
      return !error;
    }
  } catch {
    return false;
  }
}

export async function fetchContentAvgImprovement(): Promise<Map<string, { avg: number; count: number }>> {
  const map = new Map<string, { avg: number; count: number }>();
  try {
    const { data, error } = await supabase.rpc('mindease_content_avg_improvement');
    if (error) throw error;
    if (!data) return map;
    (data as any[]).forEach((row) => {
      map.set(String(row.content_id), {
        avg: Number(row.avg_drop || 0),
        count: Number(row.n || 0)
      });
    });
  } catch (error) {
    console.error('Admin content aggregate unavailable:', error);
    throw error;
  }
  return map;
}

/**
 * 7. MODULE 10 ADMIN AGGREGATE RPCs, LOGS, REPORTS & EDGE FUNCTION DELETE
 */
export async function fetchAdminStressDistribution(): Promise<{ low: number; moderate: number; high: number }> {
  const result = { low: 0, moderate: 0, high: 0 };
  try {
    const { data, error } = await supabase.rpc('mindease_admin_stress_distribution');
    if (error) throw error;
    if (!data) return result;
    (data as any[]).forEach((row) => {
      const cat = String(row.category || '').toLowerCase();
      const count = Number(row.n || 0);
      if (cat === 'low') result.low = count;
      else if (cat === 'moderate') result.moderate = count;
      else if (cat === 'high') result.high = count;
    });
  } catch (error) {
    console.error('Admin stress aggregate unavailable:', error);
    throw error;
  }
  return result;
}

export async function fetchAdminDailyActive(days = 7): Promise<{ day: string; students: number }[]> {
  try {
    const { data, error } = await supabase.rpc('mindease_admin_daily_active', { days });
    if (error) throw error;
    if (!data) return [];
    return (data as any[]).map((row) => ({
      day: String(row.day),
      students: Number(row.students || 0)
    }));
  } catch (error) {
    console.error('Admin activity aggregate unavailable:', error);
    throw error;
  }
}

export async function fetchAdminActiveStudents(days = 7): Promise<number | null> {
  try {
    const { data, error } = await supabase.rpc('mindease_admin_active_students', { days });
    if (error) throw error;
    if (data == null) return 0;
    return Number(data);
  } catch (error) {
    console.error('Admin active-student aggregate unavailable:', error);
    throw error;
  }
}

export async function fetchAdminContentStats(): Promise<Map<string, { avg: number; count: number }>> {
  const map = new Map<string, { avg: number; count: number }>();
  try {
    const { data, error } = await supabase.rpc('mindease_admin_content_stats');
    if (error) throw error;
    if (!data) return map;
    (data as any[]).forEach((row) => {
      map.set(String(row.content_id), {
        avg: Number(row.avg_drop || 0),
        count: Number(row.n || 0)
      });
    });
  } catch (error) {
    console.error('Admin content aggregate unavailable:', error);
    throw error;
  }
  return map;
}

export async function fetchReportedPosts(): Promise<any[]> {
  try {
    const { data, error } = await supabase
      .from('post_reports')
      .select('id, reporter_id, reason, status, created_at, reporter:profiles!post_reports_reporter_id_fkey(full_name)')
      .order('created_at', { ascending: false });
    if (error) throw error;
    if (!data) return [];
    return data.map((row: any) => {
      const reporter = Array.isArray(row.reporter) ? row.reporter[0] : row.reporter;
      const reporterName = typeof reporter?.full_name === 'string' ? reporter.full_name.trim() : '';
      return {
        id: row.id,
        authorId: '',
        authorName: '',
        reportedBy: reporterName || 'Unknown Reporter',
        reason: row.reason || 'No reason provided',
        date: row.created_at ? new Date(row.created_at).toLocaleString() : '',
        contentSnippet: '',
        status: row.status === 'hidden' ? 'reviewed' : row.status
      };
    });
  } catch (err) {
    console.error('Failed to fetch student reports from Supabase:', err);
    throw err;
  }
}

export async function fetchActivityLogs(): Promise<any[]> {
  try {
    const { data, error } = await supabase
      .from('activity_logs')
      .select('id, user_id, created_at, message, category')
      .order('created_at', { ascending: false })
      .limit(100);
    if (error) throw error;
    if (!data) return [];
    return data.map((row: any) => ({
      id: row.id,
      userId: row.user_id || undefined,
      timestamp: row.created_at ? new Date(row.created_at).toLocaleString() : '',
      message: row.message,
      category: row.category
    }));
  } catch (error) {
    console.error('Unable to load admin activity log:', error);
    throw error;
  }
}

export async function insertActivityLog(message: string, category: 'auth' | 'assessment' | 'appointment' | 'system'): Promise<boolean> {
  try {
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return false;
    const { error } = await supabase.from('activity_logs').insert([{
      user_id: user.id,
      message,
      category
    }]);
    if (error) console.warn('Activity log insert notice:', error.message);
    return !error;
  } catch {
    return false;
  }
}

