// Google OAuth for a service account (RS256 JWT, WebCrypto) and FCM HTTP v1.
// Works in Deno (Edge Function) and Node (tests).

export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

const scope = 'https://www.googleapis.com/auth/firebase.messaging';
const googleTokenUri = 'https://oauth2.googleapis.com/token';

const encoder = new TextEncoder();

export function base64url(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function pemToDer(pem: string): Uint8Array {
  // A key pasted into the dashboard may keep the JSON's « \n » as written
  // characters (one backslash or more) instead of line breaks: drop those too.
  const body = pem.replace(/\\+[nr]/g, '').replace(/-----[A-Z ]+-----/g, '').replace(/\s+/g, '');
  // Anything else that isn't base64 is named by its code (never the key itself).
  const odd = [...new Set(body.replace(/[A-Za-z0-9+/=]/g, ''))]
    .map((c) => `U+${c.codePointAt(0)!.toString(16).toUpperCase().padStart(4, '0')}`);
  if (odd.length || body.length % 4) {
    throw new Error(`FCM_SERVICE_ACCOUNT: private_key is not a PEM key (${body.length} base64 ` +
      `characters, unexpected: ${odd.join(' ') || 'none'})`);
  }
  return Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
}

/** A signed assertion asking Google for an FCM access token. */
export async function signedJwt(account: ServiceAccount, now = Date.now()): Promise<string> {
  const iat = Math.floor(now / 1000);
  const header = base64url(encoder.encode(JSON.stringify({ alg: 'RS256', typ: 'JWT' })));
  const claims = base64url(encoder.encode(JSON.stringify({
    iss: account.client_email,
    scope,
    aud: account.token_uri ?? googleTokenUri,
    iat,
    exp: iat + 3600,
  })));
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(account.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const input = `${header}.${claims}`;
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, encoder.encode(input));
  return `${input}.${base64url(new Uint8Array(signature))}`;
}

let cached: { token: string; until: number } | null = null;

/** An access token, reused until five minutes before it expires. */
export async function accessToken(account: ServiceAccount, fetcher = fetch): Promise<string> {
  if (cached && cached.until > Date.now()) return cached.token;
  const res = await fetcher(account.token_uri ?? googleTokenUri, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: await signedJwt(account),
    }),
  });
  if (!res.ok) throw new Error(`oauth ${res.status}: ${await res.text()}`);
  const body = await res.json() as { access_token: string; expires_in: number };
  cached = { token: body.access_token, until: Date.now() + (body.expires_in - 300) * 1000 };
  return body.access_token;
}

/** True when FCM says the token will never work again: forget it. */
export function isDeadToken(status: number, body: unknown): boolean {
  const error = (body as { error?: { status?: string; details?: { errorCode?: string }[] } })?.error;
  if (!error) return false;
  if (error.details?.some((d) => d.errorCode === 'UNREGISTERED')) return true;
  return status === 404 && error.status === 'NOT_FOUND';
}

export type SendResult = 'sent' | 'dead' | 'failed';

export async function send(
  account: ServiceAccount,
  access: string,
  message: unknown,
  fetcher = fetch,
): Promise<SendResult> {
  const res = await fetcher(
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
    {
      method: 'POST',
      headers: { Authorization: `Bearer ${access}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ message }),
    },
  );
  if (res.ok) return 'sent';
  const body = await res.json().catch(() => null);
  if (isDeadToken(res.status, body)) return 'dead';
  console.error('fcm', res.status, JSON.stringify(body));
  return 'failed';
}

/** Compares secrets without stopping at the first difference. */
export function sameSecret(given: string, expected: string): boolean {
  const a = encoder.encode(given);
  const b = encoder.encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return b.length > 0 && diff === 0;
}
