// Supabase Edge Function: sends a phone push message (Firebase Cloud Messaging)
// whenever a new row is added to the `notifications` table.
//
// Setup is explained in PUSH_SETUP.md. This file is NOT part of the Vite app;
// it is deployed separately with the Supabase CLI.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const serviceAccount = JSON.parse(Deno.env.get('FIREBASE_SERVICE_ACCOUNT') ?? '{}');
const WEBHOOK_SECRET = Deno.env.get('WEBHOOK_SECRET') ?? '';

const b64url = (input: ArrayBuffer | string): string => {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : new Uint8Array(input);
  let bin = '';
  bytes.forEach((b) => (bin += String.fromCharCode(b)));
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
};

// Exchanges the Firebase service account for a short-lived Google access token.
async function getAccessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: 'RS256', typ: 'JWT' };
  const claim = {
    iss: serviceAccount.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600
  };
  const unsigned = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(claim))}`;

  const pem = String(serviceAccount.private_key)
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s+/g, '');
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    'pkcs8',
    der,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(unsigned));
  const assertion = `${unsigned}.${b64url(signature)}`;

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion
    })
  });
  const json = await res.json();
  if (!json.access_token) throw new Error(`Could not get Google token: ${JSON.stringify(json)}`);
  return json.access_token as string;
}

Deno.serve(async (req) => {
  // Only the Supabase database webhook (which knows the secret) may call this function.
  if (WEBHOOK_SECRET && req.headers.get('x-webhook-secret') !== WEBHOOK_SECRET) {
    return new Response('Forbidden', { status: 403 });
  }

  const payload = await req.json();
  const record = payload?.record;
  if (!record?.user_id) return new Response('No record', { status: 400 });

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  );

  const { data: tokens, error } = await supabase
    .from('device_tokens')
    .select('token')
    .eq('user_id', record.user_id);
  if (error) return new Response(error.message, { status: 500 });
  if (!tokens || tokens.length === 0) return new Response('No devices', { status: 200 });

  const accessToken = await getAccessToken();
  const url = `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;

  let sent = 0;
  for (const { token } of tokens) {
    const res = await fetch(url, {
      method: 'POST',
      headers: { Authorization: `Bearer ${accessToken}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        message: {
          token,
          notification: { title: record.title ?? 'MindEase', body: record.body ?? '' },
          android: {
            priority: 'HIGH',
            notification: {
              channel_id: 'mindease-default',
              icon: 'ic_stat_mindease',
              color: '#315F56'
            }
          }
        }
      })
    });
    if (res.ok) {
      sent++;
    } else if (res.status === 404 || res.status === 400) {
      // The app was uninstalled or the token expired: forget it.
      await supabase.from('device_tokens').delete().eq('token', token);
    }
  }

  return new Response(JSON.stringify({ sent }), { headers: { 'Content-Type': 'application/json' } });
});
