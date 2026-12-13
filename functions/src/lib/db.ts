// Firestore access for the functions (Admin SDK: the security rules don't
// apply here, these functions are the rules). Collections keep the former
// table names and column names.
import { getApps, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

if (getApps().length === 0) initializeApp();

export const db: Firestore = getFirestore();
db.settings({ ignoreUndefinedProperties: true });

export const C = {
  profiles: 'profiles',
  students: 'student_profiles',
  employers: 'employer_profiles',
  posts: 'posts',
  applications: 'applications',
  invitations: 'invitations',
  notifications: 'notifications',
  deviceTokens: 'device_tokens',
  support: 'support_messages',
  wilayas: 'wilayas',
  communes: 'communes',
} as const;

export { FieldValue, Timestamp };

export type Row = Record<string, unknown>;

/** A business rule refused the call: the message is the rule's name (the
 *  same names as the former SQL, read by lib/core/backend/errors.dart). */
export function rule(name: string): HttpsError {
  return new HttpsError('failed-precondition', name);
}

/** A value breaks a constraint (former CHECK constraint names). */
export function invalid(name: string): HttpsError {
  return new HttpsError('invalid-argument', name);
}

export function denied(name = 'permission denied'): HttpsError {
  return new HttpsError('permission-denied', name);
}

/** Timestamp → ISO string (what the app's fromRow reads). */
export function iso(v: unknown): string | null {
  if (v instanceof Timestamp) return v.toDate().toISOString();
  if (v instanceof Date) return v.toISOString();
  return typeof v === 'string' ? v : null;
}

export function millis(v: unknown): number {
  if (v instanceof Timestamp) return v.toMillis();
  if (v instanceof Date) return v.getTime();
  return typeof v === 'string' ? Date.parse(v) : 0;
}

/** Reads many documents of one collection at once (missing ones skipped). */
export async function getMany(collection: string, ids: Iterable<string>): Promise<Map<string, Row>> {
  const unique = [...new Set(ids)];
  const out = new Map<string, Row>();
  for (let i = 0; i < unique.length; i += 300) {
    const refs = unique.slice(i, i + 300).map((id) => db.collection(collection).doc(id));
    if (refs.length === 0) continue;
    for (const snap of await db.getAll(...refs)) {
      if (snap.exists) out.set(snap.id, snap.data() as Row);
    }
  }
  return out;
}

export function strings(v: unknown): string[] {
  return Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : [];
}

/** A document as the app reads it: timestamps as ISO strings, no undefined. */
export function clean(row: Row): Row {
  const out: Row = {};
  for (const [k, val] of Object.entries(row)) {
    if (val === undefined) continue;
    out[k] = val instanceof Timestamp ? val.toDate().toISOString() : val;
  }
  return out;
}
