export type UserRole = 'admin' | 'student' | 'counsellor';

export type StressCategory = 'Low' | 'Moderate' | 'High';

export interface UserProfile {
  id: string;
  name: string;
  email: string;
  role: UserRole;
  avatar?: string;
  title?: string;
  department?: string;
  shareDataWithCounsellor?: boolean;
  isActive?: boolean;
  createdAt?: string;
}

export interface StressAssessment {
  id: string;
  studentId: string;
  score: number; // 0 - 100 scale (validated PSS-10 university scoring)
  category: StressCategory;
  date: string;
  factors?: string[];
  notes?: string;
}

export interface DailyHabit {
  id: string;
  studentId: string;
  date: string;
  sleepHours: number | null;
  screenTimeHours: number | null;
  stepCount: number | null;
  waterGlasses?: number;
  moodRating?: number;
}

export type SessionType = 'video' | 'voice' | 'chat';
export type AppointmentStatus = 'pending' | 'confirmed' | 'completed' | 'cancelled';

export interface Appointment {
  id: string;
  studentId: string;
  studentName: string;
  studentAvatar?: string;
  counsellorId: string;
  counsellorName: string;
  date: string;
  time: string;
  scheduledAt?: string;
  sessionType: SessionType;
  fee?: string;
  status: AppointmentStatus;
  notes?: string;
}

export interface ReportedPost {
  id: string;
  authorId: string;
  authorName: string;
  reportedBy: string;
  reason: string;
  date: string;
  contentSnippet: string;
  status: 'open' | 'reviewed' | 'dismissed';
}

export interface ActivityLogItem {
  id: string;
  userId?: string;
  timestamp: string;
  message: string;
  category: 'auth' | 'assessment' | 'appointment' | 'system';
}

export interface WellnessResource {
  id: string;
  title: string;
  category: 'breathing' | 'mindfulness' | 'sleep' | 'exam-prep';
  durationMinutes: number;
  description: string;
  iconName: string;
}

export interface SupabaseConfig {
  url: string;
  anonKey: string;
  isConnected: boolean;
}
