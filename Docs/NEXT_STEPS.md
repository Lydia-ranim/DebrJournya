# Next steps (written 2026-12-10)

What is left after the branch `push-notifications-and-account`, in the order to do it. Each step says who does it,
what to do, and how to know it is done. Update this file in the same change as the work (tick the box, add the date).

Rules that apply to every step (CLAUDE.md): one feature per session, FR + AR and light + dark, `flutter analyze` and
`flutter test` green before a commit, every business rule on the server too (a Cloud Function in `functions/src`
+ a case in `functions/test/rules.test.ts`), secrets only in dashboards.

**2026-12-13: the backend moved from Supabase to Firebase** (branch `firebase`, CLAUDE.md §9). Items below that
name SQL, migrations or the Supabase dashboard date from before: do them the Firebase way
(`Docs/setup/firebase.md`).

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
      Goldens done on Linux (2026-12-12). **To check on a phone:** the
      share sheet opens with the PDF (WhatsApp, Gmail, Files) and the PDF opens in a reader, FR and AR.
- [x] **F6 CV joint + alertes de statut** (2026-12-10): B9 « CV joint » (CV or « Ne pas joindre de CV », default from
      E4 « CV par défaut »); the application stores the CV's language (`applications.cv_language`, migration
      `20261210150000_cv_attached.sql`, rules cases 51, 54.1, 54.2, 87.1); C7 shows « CV joint » → « Voir » opens it,
      drawn on the employer's phone from what C7 already reads (no phone / e-mail, no student-only parts). Status
      alerts: a count on « Candidatures » for decisions not seen yet (kept on the phone, `decisionsSeen`), cleared on
      that tab; the push banner (already built) shows them live. **Not done:** the employer's copy has no
      « via DebrJournya » experiences (needs an RPC returning the student's past accepted posts for an application
      with a CV; plan it with B12/F8 history); no badge for « Vue ». `b9_confirm` goldens done on Linux (2026-12-12). (Server rules ported to `functions/` on 2026-12-13.)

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

## 2. Firebase setup (no code)

**Who:** the owner of the Firebase project `debrjournya-586af`. Full checklist: `Docs/setup/firebase.md`.

1. Console: Blaze + budget alert, Firestore and Storage in **europe-west1**, Email/Password sign-in, the Android
   app, `google-services.json` handed to the team by hand.
2. `npx firebase-tools login`, then `cd functions && npm test && npm run deploy`.
3. Seed: `read -s QA_PASSWORD && export QA_PASSWORD`, `gcloud auth application-default login`,
   `npm run seed -- --live`.
4. Check on two phones (§5 of the checklist): a new address gets the confirmation e-mail (this replaces the Gmail
   SMTP that never worked), apply → push to the employer, accept → push to the student and the phone revealed.
   Then update CLAUDE.md §0 « Live problems ».

### 2c. Google sign-in (not built on Firebase)
Hidden since 2026-12-12. To bring it back: `google_sign_in` + `FirebaseAuth.signInWithCredential`, the app's SHA-1
(debug and release) in the Firebase console, Google enabled in Authentication. Plan it in its own session.

---

## 3. D4 Signaler / bloquer (F11, Must, was due for the beta)

**Who:** Claude (one session). Mockup: `Docs/design/light/D4 · Signaler bloquer.png`.
**Rule (CLAUDE.md §3):** reports are anonymous; **3 reports from different users hide the item until review**;
blocking hides the other side from each other.

1. **Server** (`functions/src/api/reports.ts`, exposed in `index.ts`):
   - collection `reports` (doc id `<reporter>_<kind>_<target>`, so once per user: reporter_id, target_kind in
     post / student / employer, target_id, reason from the mockup's list, details ≤ 300 without contacts,
     created_at); callable `report`. Collection `blocks` (`<blocker>_<blocked>`); callables `block` / `unblock`.
   - in the same transaction as a report: when 3 different users reported the target, set `hidden_at` on the
     post / student_profiles / employer_profiles doc.
   - `feed`, `postApplicants`, `myApplications`, `postSuggestions` skip hidden items and anything between blocked
     users.
   - Cases in `functions/test/rules.test.ts`: report once, not twice; 2 reports → visible; 3rd from another user →
     hidden; the same user three times → still visible; blocked employer's posts gone from the student's feed;
     blocked student gone from the employer's applicants; no auth → refused.
2. **Dart:** `features/report/` → `domain/report.dart` (reasons enum), `data/report_repository.dart` (Firebase +
   fake on `FakeBackend`, same rules), `report_sheet.dart` (bottom sheet as in the mockup: reasons as choice rows,
   optional details, « Bloquer aussi » toggle, « Envoyer »), a `ReportCubit` in `logic/` (busy / sent / offline).
3. **Entry points:** B7 / B8 (⋯ menu → « Signaler »), C7 (« Signaler ou bloquer »), the public employer card.
4. **Texts:** FR + AR keys `d4…`; anonymous notice « L'autre personne ne saura pas que c'est toi ».
5. **Tests:** `test/screens/report_sheet_test.dart` (goldens, robustness, interactions), `test/unit/report_cubit_test.dart`,
   fake-backend parity cases, an app flow: report a post three times from three students → it leaves the feed.

**Done when:** analyze + tests green, `npm test` green in `functions/`, deployed, CLAUDE.md §0 table updated.

---

## 4. D1 Notifications + rappel avant une mission (F10, Must, was due for the beta)

**Who:** Claude (one or two sessions). Mockup: `Docs/design/light/D1 · Notifications.png`.
**Open question to answer first (CLAUDE.md §9 item 9):** reminder **2 h before** (spec) or **the day before + 2 h
before** (design D2)? Write the answer in §9.

### 4a. D1 list (the `notifications` collection is already written by `apply` / `decide`)
1. Callables `myNotifications` (own docs, newest first, 50), `markNotificationsRead` (sets `read_at`),
   `unreadNotifications`, with rule cases; `features/notifications/data/notification_repository.dart` over them;
   fake on `FakeBackend` (the fake writes a notification when an application is made / decided, as the functions do).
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
| — | ~~goldens re-rendered on Linux~~ done 2026-12-12 (user approved); C4 « Publier » overlap and E3 margin fixed the same day | |
