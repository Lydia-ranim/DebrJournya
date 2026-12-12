# Next steps (written 2026-12-10)

What is left after the branch `push-notifications-and-account`, in the order to do it. Each step says who does it,
what to do, and how to know it is done. Update this file in the same change as the work (tick the box, add the date).

Rules that apply to every step (CLAUDE.md): one feature per session, FR + AR and light + dark, `flutter analyze` and
`flutter test` green before a commit, every business rule in SQL too (+ a case in `supabase/tests/rules.sql`),
secrets only in dashboards.

---

## 0. This batch: F4 · F6 · F9 · D5 (Claude, 2026-12-10)

Built one at a time on the branch `push-notifications-and-account`; each line is ticked when it is committed and
pushed with analyze + tests green (so the branch always works).

- [x] **D5 Aide / Confidentialité / CGU** (2026-12-10): tabs, FAQ, « Nous écrire » (table `support_messages`,
      5 a day, read in the dashboard), privacy policy and terms; sign-up links and the D2 « À propos » rows open it.
      **To do by a person:** have the privacy and terms texts (`d5Privacy…`, `d5Terms…` in the ARB files) read by
      someone who knows Law 18-07 before the public launch (hosting in the EU may need an ANPDP declaration).
- [x] **F4 Modifier une annonce** (2026-12-10): C5 « Modifier » opens C3 filled in, « Enregistrer » saves. Type
      fixed; once someone is accepted, dates / hours / pay are locked; places ≥ accepted; closed posts can't change.
      Migration `20261210140000_edit_post.sql` + rules cases 35.x, 79.x, 83.1.
- [x] **F9 Mon CV (E1 / E3 / E4)** (2026-12-10): E1 tab (completeness ring, « Rempli automatiquement »), E3
      preview (tap a part: summary, other experiences, interests kept on the phone; name / school / skills open the
      profile; FR ⇄ AR switch), E4 (A4 PDF made on the phone with `pdf`, « Partager » through `share_plus`,
      « CV par défaut » switch saved for F6). Accepted applications that started become « via DebrJournya »
      experiences. No server change. **Not done (no mockup action for it, choose later):** E2 template choice,
      photo, reordering, a separate « Télécharger » (the share sheet has « Enregistrer dans Fichiers »).
      **To do on Linux:** the new `e1_cv`, `e3_cv_edit`, `e4_cv_export` goldens. **To check on a phone:** the
      share sheet opens with the PDF (WhatsApp, Gmail, Files) and the PDF opens in a reader, FR and AR.
- [x] **F6 CV joint + alertes de statut** (2026-12-10): B9 « CV joint » (CV or « Ne pas joindre de CV », default from
      E4 « CV par défaut »); the application stores the CV's language (`applications.cv_language`, migration
      `20261210150000_cv_attached.sql`, rules cases 51, 54.1, 54.2, 87.1); C7 shows « CV joint » → « Voir » opens it,
      drawn on the employer's phone from what C7 already reads (no phone / e-mail, no student-only parts). Status
      alerts: a count on « Candidatures » for decisions not seen yet (kept on the phone, `decisionsSeen`), cleared on
      that tab; the push banner (already built) shows them live. **Not done:** the employer's copy has no
      « via DebrJournya » experiences (needs an RPC returning the student's past accepted posts for an application
      with a CV; plan it with B12/F8 history); no badge for « Vue ». **To do on Linux:** `b9_confirm` goldens (new
      section). **Apply the migration** with the others in §2.

All four are done. Anything not ticked here when a session ends was not finished: start from the last commit.

---

## 1. Merge this branch

**Who:** Lydia. **Why:** teammates work on `main` only (CLAUDE.md §10).

1. Read the diff on GitHub (branch `push-notifications-and-account`): `git diff main...push-notifications-and-account`.
2. Merge into `main` (pull request or `git checkout main && git merge push-notifications-and-account && git push`).
3. Tell the group: pull, then `flutter pub get` (new packages: sqflite, flutter_bloc, firebase_core,
   firebase_messaging, plus those of this batch).

**Done when:** `main` on GitHub has the commits, a teammate's `flutter analyze && flutter test` is clean.

---

## 2. Dashboard setup (no code)

**Who:** whoever holds the Gmail account and the Supabase / Firebase access. Secrets go in the dashboards only,
never in the chat, a file or Git.

### 2a. E-mail codes (sign-up, new e-mail, forgotten password)
Full checklist: `Docs/setup/auth_providers.md` §1. In short:
1. Gmail: turn on 2-Step Verification, create an **app password** named `Supabase`.
2. Supabase → Authentication → Emails → SMTP: `smtp.gmail.com`, port `465`, the Gmail address, the app password,
   sender name `DebrJournya`.
3. Authentication → Rate limits: e-mails per hour → 30.
4. Authentication → Providers → Email: **Confirm email ON**, **Secure email change OFF**, **Email OTP length 8**.
5. Authentication → Emails → Templates: « Confirm signup », « Change email address », « Reset password » show
   `{{ .Token }}` (texts in the checklist).
6. Check: sign up with an address never used before → the e-mail with 8 digits arrives → the app accepts it → A6.
   In Logs → Auth: `/signup` 200 then `/verify` 200. Then delete the « Live problems » line 1 in CLAUDE.md §0.

### 2b. Push notifications
Full checklist: `Docs/setup/push_notifications.md`. In short:
1. Firebase console: new project `DebrJournya` (Analytics off), Android app `com.debrjournya.debrjournya`,
   download `google-services.json` into `android/app/`, run `python3 -I tool/firebase_android_values.py`.
2. Firebase → Project settings → Service accounts → Generate new private key.
3. Supabase → Edge Functions → Secrets: `FCM_SERVICE_ACCOUNT` = the JSON content, `PUSH_SECRET` = a long random
   string. Delete the JSON file.
4. Apply `supabase/migrations/20261210120000_push.sql` and `20261210130000_support_messages.sql`, `20261210140000_edit_post.sql`, `20261210150000_cv_attached.sql`, `20261212090000_optional_description_nearby_feed.sql` (and every
   later migration of this batch, in date order), run
   `supabase/tests/rules.sql` in the SQL editor → `rules: N/N OK`.
   **Done 2026-12-12** (Claude, through the Supabase connector): the 5 migrations applied, `rules: 143/143 OK`
   (two D5 cases and the `emp3` activity in `rules.sql` fixed first).
5. `supabase functions deploy push --project-ref owqidxoazgcndjlcnano --no-verify-jwt`.
6. SQL editor: `vault.create_secret(<function URL>, 'push_function_url')` and
   `vault.create_secret(<PUSH_SECRET>, 'push_secret')`.
7. Check on two Android phones (student + employer): apply → employer gets « Nouvelle candidature »; accept →
   student gets « Candidature acceptée »; tap → the right screen.

### 2c. Google sign-in (still broken, CLAUDE.md §0 problem 3)
1. Install a debug build on a real Android phone (`flutter run --dart-define-from-file=env/dev.json`).
2. Sign in with Google; watch `adb logcat | grep -i -E "flutter|supabase"` and Supabase Logs → Auth.
3. If no `/token` request: check that the deep link `com.debrjournya.debrjournya://login-callback` opens the app
   (`adb shell am start -a android.intent.action.VIEW -d "com.debrjournya.debrjournya://login-callback"`) and that
   the redirect URL is in Authentication → URL Configuration. Paste the logs to Claude.

---

## 3. D4 Signaler / bloquer (F11, Must, was due for the beta)

**Who:** Claude (one session). Mockup: `Docs/design/light/D4 · Signaler bloquer.png`.
**Rule (CLAUDE.md §3):** reports are anonymous; **3 reports from different users hide the item until review**;
blocking hides the other side from each other.

1. **Migration** `supabase/migrations/<date>_reports.sql`:
   - `public.reports (id, reporter_id → auth.users, target_kind check in ('post','student','employer'), target_id
     uuid, reason check in (…the mockup's reasons…), details safe_text ≤ 300, created_at, unique (reporter_id,
     target_kind, target_id))`; RLS: insert own only (`reporter_id = auth.uid()`), no select for users.
   - `public.blocks (blocker_id, blocked_id, created_at, primary key both)`; RLS: insert / delete / select own.
   - `posts.hidden_at timestamptz`, `student_profiles.hidden_at`, `employer_profiles.hidden_at`; an AFTER INSERT
     trigger on `reports` sets `hidden_at = now()` when `count(distinct reporter_id) >= 3` for that target.
   - `feed()`, `post_applicants()`, `my_applications()` skip hidden items and anything between blocked users.
   - Cases in `rules.sql`: report once, not twice; 2 reports → visible; 3rd from another user → hidden; the same
     user three times → still visible; blocked employer's posts gone from the student's feed; blocked student gone
     from the employer's applicants; anon cannot report.
2. **Dart:** `features/report/` → `domain/report.dart` (reasons enum), `data/report_repository.dart` (Supabase +
   fake on `FakeBackend`, same rules), `report_sheet.dart` (bottom sheet as in the mockup: reasons as choice rows,
   optional details, « Bloquer aussi » toggle, « Envoyer »), a `ReportCubit` in `logic/` (busy / sent / offline).
3. **Entry points:** B7 / B8 (⋯ menu → « Signaler »), C7 (« Signaler ou bloquer »), the public employer card.
4. **Texts:** FR + AR keys `d4…`; anonymous notice « L'autre personne ne saura pas que c'est toi ».
5. **Tests:** `test/screens/report_sheet_test.dart` (goldens, robustness, interactions), `test/unit/report_cubit_test.dart`,
   fake-backend parity cases, an app flow: report a post three times from three students → it leaves the feed.

**Done when:** analyze + tests green, `rules.sql` all OK on the live database, CLAUDE.md §0 table updated.

---

## 4. D1 Notifications + rappel avant une mission (F10, Must, was due for the beta)

**Who:** Claude (one or two sessions). Mockup: `Docs/design/light/D1 · Notifications.png`.
**Open question to answer first (CLAUDE.md §9 item 9):** reminder **2 h before** (spec) or **the day before + 2 h
before** (design D2)? Write the answer in §9.

### 4a. D1 list (server data already exists since the push migration)
1. `features/notifications/data/notification_repository.dart`: `list()` (select own rows from
   `public.notifications`, newest first, 50), `markAllRead()` (update `read_at`), `unreadCount()`; fake on
   `FakeBackend` (the fake writes a notification when an application is made / decided, as the SQL triggers do).
2. `notifications_screen.dart` (D1): rows with icon per kind, title, post title, relative time (« il y a 2 h »),
   unread dot; tap → same destinations as a push (`pushDestination`); empty state (F « Fil vide » style);
   offline → cached copy (`core/storage/cache.dart`, new list key).
3. Bell on B4 (and the employer « Alertes » tab, which shows D1 instead of « Bientôt ») with an unread badge;
   opening D1 marks everything read.
4. `PushScope`: a push while the app is open also refreshes the unread count.
5. Tests: screen (goldens, robustness, interactions), repository fake parity, app flow (apply as student → employer
   sees 1 unread → opens D1 → badge gone).

### 4b. Local reminder before an accepted shift (works offline)
1. Add `flutter_local_notifications` + `timezone` (check the APK size stays < 40 MB; record in CLAUDE.md §4).
2. `core/notifications/reminders.dart`: schedule / cancel per accepted application, at the agreed times, using the
   post's date and start time (recurring posts: the next occurrence, rescheduled at each launch). Android 13+:
   ask permission (already asked for push); Android 12+: inexact alarms are enough (no exact-alarm permission).
3. When: after `myApplications()` loads (B10 and at launch), diff accepted shifts vs scheduled ids → schedule new,
   cancel gone (declined / account deleted / sign-out cancels all).
4. Texts FR + AR: « Rappel : {title} demain à {time} » / « … dans 2 h ».
5. D2 « Notifications » toggles (push, rappels) saved in prefs; off → cancel all.
6. Tests: unit tests on the schedule computation (dates, overnight shifts, recurring days, past shifts skipped) with
   a fake scheduler; app flow: accepted application → one reminder scheduled; sign-out → none.

**Done when:** a reminder fires on the Android 10 emulator in airplane mode; analyze + tests green.

---

## 5. Then (before 8 Jan 2027, all Must)

| Feature | What | Notes |
|---|---|---|
| F8 | C10 mark completed / no-show, B12 history, 2 no-shows → 30-day suspension | fixes the 2 known gaps (one-day post open until midnight, accepting on a past post) |
| F3 | exam / holiday exceptions on the weekly grid | Claude designs (no mockup) |
| F5 | B5 filters, more than 50 posts (paging) | |
| F12 | C2 employer verification (upload, badge) | needed for unpaid events (CLAUDE.md §3) |
| — | release signing key (Play Store refuses the debug key) | keystore kept out of Git |
| — | goldens re-rendered on Linux (B4, B10, C4, C6, D2, account screens, this batch) | `--update-goldens` after looking |
