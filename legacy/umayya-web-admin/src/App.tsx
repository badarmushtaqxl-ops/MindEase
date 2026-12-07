import React, { useEffect, useState } from 'react';
import { LoaderCircle } from 'lucide-react';
import { AuthScreen } from './components/auth/AuthScreen';
import { AdminDashboard } from './components/admin/AdminDashboard';
import { isSupabaseConfigured, supabase } from './services/realDb';
import {
  loadAppState,
  subscribeToState,
  syncWithSupabase,
  logoutUser,
  AppState
} from './services/storage';

export function App() {
  const [appState, setAppState] = useState<AppState>(loadAppState());
  const [isRestoringSession, setIsRestoringSession] = useState(isSupabaseConfigured);
  const [authNotice, setAuthNotice] = useState<string | null>(null);

  useEffect(() => {
    if (!isSupabaseConfigured) {
      return;
    }
    let mounted = true;
    const unsubscribe = subscribeToState(() => {
      if (mounted) setAppState(loadAppState());
    });

    // Do not trust cached browser identity; restore only a verified active admin.
    void syncWithSupabase().then(() => {
      if (!mounted) return;
      setAppState(loadAppState());
      setIsRestoringSession(false);
    });

    const { data: authListener } = supabase.auth.onAuthStateChange((event) => {
      if (event === 'SIGNED_OUT') {
        void syncWithSupabase().then(() => {
          if (mounted) setAppState(loadAppState());
        });
      }
    });

    return () => {
      mounted = false;
      unsubscribe();
      authListener.subscription.unsubscribe();
    };
  }, []);

  const handleLogout = async () => {
    await logoutUser();
    setAppState(loadAppState());
    setAuthNotice('You have been signed out securely.');
  };

  const handleAuthSuccess = () => {
    setAppState(loadAppState());
    setAuthNotice(null);
    void syncWithSupabase();
  };

  if (!isSupabaseConfigured) {
    return (
      <main className="min-h-screen bg-[#FAF5EC] flex items-center justify-center px-6 py-10">
        <section className="w-full max-w-xl rounded-3xl bg-white border border-[#D5E3DB] p-7 sm:p-9 text-center shadow-sm">
          <div className="mx-auto mb-4 w-12 h-12 rounded-2xl bg-[#315F56] text-white flex items-center justify-center text-2xl font-extrabold">M</div>
          <h1 className="text-xl font-extrabold text-[#315F56]">Connect MindEase to Supabase</h1>
          <p className="mt-3 text-sm leading-6 text-[#617B74]">The Admin Portal needs your Supabase project URL and publishable/anon key before sign-in can work.</p>
          <ol className="mt-5 text-left text-sm leading-7 text-[#4F6862] list-decimal pl-5">
            <li>Copy <code>.env.example</code> to <code>.env</code> in this folder.</li>
            <li>Fill in <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_ANON_KEY</code>.</li>
            <li>Restart the development server or rebuild the web app.</li>
          </ol>
          <p className="mt-4 text-xs text-[#9A6A50]">Never use a service-role key in browser code.</p>
        </section>
      </main>
    );
  }

  if (isRestoringSession) {
    return (
      <main className="min-h-screen bg-[#FAF5EC] flex items-center justify-center px-6">
        <div className="flex flex-col items-center gap-3 text-center">
          <div className="w-12 h-12 rounded-2xl bg-[#315F56] text-white flex items-center justify-center">
            <span className="text-2xl font-extrabold">M</span>
          </div>
          <LoaderCircle size={22} className="animate-spin text-[#528477]" />
          <p className="text-xs font-semibold text-[#617B74]">Checking your secure session...</p>
        </div>
      </main>
    );
  }

  const user = appState.currentUser;
  if (user?.role === 'admin' && user.isActive === true) {
    return <AdminDashboard state={appState} onLogout={handleLogout} />;
  }

  return <AuthScreen onAuthSuccess={handleAuthSuccess} notice={authNotice} />;
}

export default App;
