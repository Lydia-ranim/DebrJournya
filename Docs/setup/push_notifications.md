# Push notifications (FCM): setup

Three pushes, decided 2026-12-10:

| When | Who gets it | Tap opens |
|---|---|---|
| A student applies | the post's employer | the post's applicants (C6) |
| The employer accepts | the student | « Mes candidatures » (B10) |
| The employer refuses | the student | « Mes candidatures » (B10) |

How it works: an application changes → a database trigger writes a row in `public.notifications` → a second trigger
calls the Edge Function `push` (pg_net, after commit) → the function sends the push with FCM to each of the user's
phones (`public.device_tokens`) in the language of the app on that phone. The text holds the post title only, never
a name or a number. The app registers its token once a signed-in user reaches home, and removes it at sign-out.

Until every step below is done, nothing is sent and everything else works as before. The app without
`firebase.xml` (step 1) simply has no push.

**Secrets:** the service-account key (step 2) can send pushes to every phone of the project. It goes into the
Supabase dashboard and nowhere else: not in Git, not in a chat, not in a shared folder. Delete the downloaded file
once it is pasted.

## 1. Firebase project and Android app (once; then each developer who builds with push)

1. <https://console.firebase.google.com> → *Add project* → name `DebrJournya`; Google Analytics **off** (CLAUDE.md §3:
   no analytics with personal data).
2. *Add app* → Android → package name `com.debrjournya.debrjournya`, nickname `DebrJournya`. Skip the SDK steps (no
   Gradle plugin: the app reads the values from step 3).
3. Download `google-services.json` into `android/app/` (Git ignores it), then run:
   ```bash
   python3 -I tool/firebase_android_values.py
   ```
   It writes `android/app/src/main/res/values/firebase.xml` (also ignored). Rebuild the app.
   Teammates get the same `google-services.json` from the person who made the project, by hand (not in the group chat).

## 2. Service account → Supabase secrets (once, by whoever owns the Firebase project)

1. Firebase console → ⚙ *Project settings* → *Service accounts* → *Generate new private key*. A JSON file downloads.
2. Supabase dashboard → project `DebrJournya` → *Edge Functions* → *Secrets* → add:
   - `FCM_SERVICE_ACCOUNT` = the whole content of that JSON file;
   - `PUSH_SECRET` = a long random string (for example the output of `openssl rand -hex 32`). Keep it for step 4.
3. Delete the JSON file.

## 3. Database and function

1. Apply `supabase/migrations/20261210120000_push.sql` (as every migration: the same file, applied and committed).
2. Run `supabase/tests/rules.sql` in the SQL editor: the report must read `rules: N/N OK` (it rolls back).
3. Deploy the function (it checks `PUSH_SECRET` itself, so the Supabase JWT check is off):
   ```bash
   supabase functions deploy push --project-ref owqidxoazgcndjlcnano --no-verify-jwt
   ```
   Its tests run without Supabase: `node --test supabase/functions/push/push_test.ts`.

## 4. Tell the database where to send (Vault)

Dashboard → *SQL editor*, with the `PUSH_SECRET` of step 2:

```sql
select vault.create_secret('https://owqidxoazgcndjlcnano.supabase.co/functions/v1/push', 'push_function_url');
select vault.create_secret('<PUSH_SECRET>', 'push_secret');
```

To change one later: `select vault.update_secret((select id from vault.secrets where name = 'push_secret'), '<new>');`
(and the Edge Function secret with it).

## 5. Check on a phone

Two Android phones (or one phone + one emulator image *with Google Play*): a student and an employer, both on a build
made after step 1, both with notifications allowed.

1. The student applies → the employer's phone shows « Nouvelle candidature »; a tap opens the post's applicants.
2. The employer accepts → the student's phone shows « Candidature acceptée »; a tap opens « Mes candidatures ».
3. App open when a push arrives → a banner at the top of the page instead, and the lists refresh.
4. Switch the student's app to Arabic, get refused → the push is in Arabic.
5. Sign out → no more pushes to that phone.

If nothing arrives:
- `select * from public.device_tokens;` empty → the app has no `firebase.xml`, or notifications were refused.
- `select status_code, content from net._http_response order by created desc limit 5;` → what the function answered
  (401: the two `PUSH_SECRET`s differ; 500 `FCM_SERVICE_ACCOUNT not set`).
- Dashboard → *Edge Functions* → `push` → *Logs*: FCM's own errors.
