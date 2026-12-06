import React, { useState } from 'react';
import { Eye, EyeOff, Lock, Mail, Loader2, ShieldCheck } from 'lucide-react';
import { MindEaseLogo } from '../illustrations/MindEaseLogo';
import { BotanicalCornerLeaf } from '../illustrations/BotanicalDecorations';
import { setUserSession } from '../../services/storage';
import { signInWithSupabase, supabase } from '../../services/realDb';

interface AuthScreenProps {
  onAuthSuccess: () => void;
  notice?: string | null;
}

export const AuthScreen: React.FC<AuthScreenProps> = ({
  onAuthSuccess,
  notice = null
}) => {
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMessage(null);
    setSuccessMessage(null);

    if (!email.trim() || !password) {
      setErrorMessage('Please enter your administrator email and password.');
      return;
    }

    setLoading(true);
    const { user, error } = await signInWithSupabase(email.trim(), password);
    setLoading(false);

    if (error || !user) {
      setErrorMessage(error || 'Unable to verify this administrator account.');
      return;
    }

    if (user.role !== 'admin' || user.isActive !== true) {
      setErrorMessage('This account is not an active administrator account. Please use the correct portal.');
      return;
    }

    setUserSession(user);
    setSuccessMessage(`Welcome back, ${user.name}. Opening the Admin Portal...`);
    onAuthSuccess();
  };

  const handleResetPassword = async () => {
    setErrorMessage(null);
    setSuccessMessage(null);
    const trimmed = email.trim();
    if (!trimmed) {
      setErrorMessage('Enter your administrator email address first to reset your password.');
      return;
    }
    setLoading(true);
    const { error } = await supabase.auth.resetPasswordForEmail(trimmed);
    setLoading(false);
    if (error) {
      setErrorMessage(error.message);
      return;
    }
    setSuccessMessage('If an account exists for that email, a password reset link has been sent.');
  };

  return (
    <div
      className="relative w-full min-h-screen bg-[#FAF5EC] select-none font-sans flex items-center justify-center p-3 sm:p-6 overflow-hidden"
    >
      <BotanicalCornerLeaf position="top-left" className="absolute -top-6 -left-6 w-36 h-36 opacity-75 hidden sm:block" />
      <BotanicalCornerLeaf position="bottom-right" className="absolute -bottom-6 -right-6 w-40 h-40 opacity-75 hidden sm:block" />

      <div className="w-full max-w-lg bg-white z-10 flex flex-col rounded-3xl sm:rounded-[36px] border border-[#D5E3DB] shadow-2xl overflow-hidden">
        <div className="bg-[#315F56] text-white p-6 sm:p-8 text-center relative overflow-hidden">
          <div className="relative z-10 flex flex-col items-center">
            <MindEaseLogo size="md" light={true} showText={true} />
            <p className="text-xs text-[#A8C5AE] font-semibold tracking-wider uppercase mt-2">University Mental Wellness System</p>
            <p className="text-xs text-[#C5D8CF] mt-1 max-w-xs leading-relaxed">Secure sign-in for authorized MindEase administrators.</p>
          </div>
        </div>

        <div className="p-6 sm:p-8 space-y-5">
          <div className="flex items-center gap-2 text-[#315F56]">
            <ShieldCheck size={19} />
            <h1 className="text-sm font-extrabold">Administrator Sign In</h1>
          </div>

          {notice && <div className="p-3 bg-[#EEE8F2] border border-[#DFD7E6] text-[#704F7E] rounded-2xl text-xs font-medium">{notice}</div>}
          {errorMessage && <div role="alert" className="p-3 bg-[#FAECE8] border border-[#EFC6BF] text-[#A9473F] rounded-2xl text-xs font-medium">{errorMessage}</div>}
          {successMessage && <div role="status" className="p-3 bg-[#EAF1E8] border border-[#CFDFD3] text-[#315F56] rounded-2xl text-xs font-bold">{successMessage}</div>}

          <form onSubmit={handleSubmit} className="space-y-3.5">
            <div>
              <label htmlFor="admin-email" className="block text-xs font-bold text-[#2C3E3A] mb-1">Administrator Email</label>
              <div className="relative">
                <Mail size={16} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
                <input id="admin-email" type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="admin@university.edu" className="w-full pl-10 pr-4 py-3 bg-[#FAF5EC]/50 border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56] focus:bg-white" />
              </div>
            </div>

            <div>
              <label htmlFor="admin-password" className="block text-xs font-bold text-[#2C3E3A] mb-1">Password</label>
              <div className="relative">
                <Lock size={16} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
                <input id="admin-password" type={showPassword ? 'text' : 'password'} autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Enter your password" className="w-full pl-10 pr-11 py-3 bg-[#FAF5EC]/50 border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56] focus:bg-white" />
                <button type="button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword((value) => !value)} className="absolute inset-y-0 right-0 px-3.5 flex items-center text-[#8EA39C] hover:text-[#315F56]">
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <button type="submit" disabled={loading} className="w-full py-3.5 px-6 rounded-2xl bg-[#315F56] hover:bg-[#264A43] text-white font-bold text-xs shadow-sm transition-all flex items-center justify-center gap-2 disabled:opacity-70">
              {loading ? <><Loader2 size={15} className="animate-spin" /> Verifying account...</> : <>Sign In to Admin Portal</>}
            </button>
          </form>

          <div className="text-center">
            <button
              type="button"
              disabled={loading}
              onClick={() => { void handleResetPassword(); }}
              className="text-xs font-semibold text-[#315F56] hover:underline disabled:opacity-50"
            >
              Forgot password?
            </button>
          </div>

          <p className="text-[11px] leading-relaxed text-[#7B928C] text-center">
            Admin accounts are created and managed by the authorized project administrator. Public registration is disabled.
          </p>
        </div>
      </div>
    </div>
  );
};
