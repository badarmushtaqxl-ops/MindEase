import { useEffect, useState } from 'react';
import { Capacitor } from '@capacitor/core';

/** True when running inside the installed Android/iOS app (Capacitor). */
export const isNativeApp = (): boolean => Capacitor.isNativePlatform();

const PHONE_QUERY = '(max-width: 640px)';

/**
 * Phone mode = installed app OR a phone-sized browser window.
 * In phone mode the student/counsellor screens fill the whole screen
 * instead of being drawn inside a fake phone frame.
 */
export function usePhoneMode(): boolean {
  const [phone, setPhone] = useState<boolean>(
    () => isNativeApp() || window.matchMedia(PHONE_QUERY).matches
  );

  useEffect(() => {
    if (isNativeApp()) return;
    const mq = window.matchMedia(PHONE_QUERY);
    const onChange = () => setPhone(mq.matches);
    mq.addEventListener('change', onChange);
    return () => mq.removeEventListener('change', onChange);
  }, []);

  return phone;
}

/** crypto.randomUUID() only exists on secure (https) pages, so keep a fallback. */
export const uuid = (): string => {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return crypto.randomUUID();
  }
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    return (c === 'x' ? r : (r & 0x3) | 0x8).toString(16);
  });
};
