// Texts and FCM payloads of the three push notifications (no I/O: tested
// with `node --test supabase/functions/push/push_test.ts`).
// No personal data: the kind and the post title only (CLAUDE.md §3).

export type Kind =
  | 'application_received'
  | 'application_accepted'
  | 'application_declined';

export type Locale = 'fr' | 'ar';

export interface Notification {
  id: string;
  user_id: string;
  kind: Kind;
  application_id: string | null;
  post_id: string | null;
  post_title: string;
}

// The title keeps its own direction inside the other language's sentence.
const isolate = (s: string) => `⁨${s}⁩`;

const texts: Record<Locale, Record<Kind, (t: string) => [string, string]>> = {
  fr: {
    application_received: (t) => ['Nouvelle candidature',
      `Quelqu’un a postulé à « ${t} ». Ouvre l’app pour voir sa candidature.`],
    application_accepted: (t) => ['Candidature acceptée',
      `Ta candidature pour « ${t} » a été acceptée. Ouvre l’app pour voir le contact.`],
    application_declined: (t) => ['Candidature refusée',
      `Ta candidature pour « ${t} » n’a pas été retenue.`],
  },
  ar: {
    application_received: (t) => ['طلب جديد',
      `وصلك طلب جديد على «${t}». افتح التطبيق لرؤيته.`],
    application_accepted: (t) => ['تم قبول طلبك',
      `قُبل طلبك على «${t}». افتح التطبيق لرؤية رقم التواصل.`],
    application_declined: (t) => ['لم يُقبل طلبك',
      `لم يُقبل طلبك على «${t}».`],
  },
};

export function localeOf(value: unknown): Locale {
  return value === 'ar' ? 'ar' : 'fr';
}

export function textsFor(n: Notification, locale: Locale): { title: string; body: string } {
  const [title, body] = texts[locale][n.kind](isolate(n.post_title.trim()));
  return { title, body };
}

/** The `message` of an FCM HTTP v1 `messages:send` request. */
export function fcmMessage(n: Notification, locale: Locale, token: string) {
  const data: Record<string, string> = { kind: n.kind };
  if (n.application_id) data.application_id = n.application_id;
  if (n.post_id) data.post_id = n.post_id;
  return {
    token,
    notification: textsFor(n, locale),
    data,
    android: {
      priority: 'high',
      // A newer notification about the same application replaces the older one.
      notification: { tag: n.application_id ?? n.id },
    },
  };
}
